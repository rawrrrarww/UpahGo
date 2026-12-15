-- Milestone 2 / part 4: payments, wallets, ledger, payouts, and the balance
-- functions. PRD Bab 7.4, 7.5, 9; BR-04, BR-05, BR-07, BR-09, BR-11, BR-12.
--
-- Money rules:
-- * bigint whole Rupiah, never float.
-- * Balances change only inside these functions, one transaction each,
--   with row locks and idempotency keys. The app cannot write any of it.
-- * Held money ("dana ditahan") is not in anyone's wallet: it is the
--   agreed_wage of accepted applications on a paid job that are not yet
--   released or refunded.

create table public.payments (
  id uuid primary key default gen_random_uuid(),
  -- BR-04: one QRIS per job, ever.
  job_id uuid not null unique references public.jobs (id) on delete restrict,
  total_amount bigint not null check (total_amount > 0),
  service_fee bigint not null default 0 check (service_fee >= 0),
  midtrans_order_id text not null unique,
  qris_string text,
  -- BR-05: valid for 10 minutes, never re-issued.
  expires_at timestamptz not null,
  status text not null default 'pending'
    check (status in ('pending', 'paid', 'expired', 'refunded')),
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint payments_paid_has_time check (status <> 'paid' or paid_at is not null),
  constraint payments_fee_below_total check (service_fee < total_amount)
);

create trigger payments_set_updated_at
  before update on public.payments
  for each row execute function private.set_updated_at();

-- Every Midtrans notification, verified or not. The unique key makes the
-- same notification arriving twice a no-op.
create table public.payment_events (
  id uuid primary key default gen_random_uuid(),
  payment_id uuid references public.payments (id) on delete restrict,
  midtrans_order_id text not null,
  midtrans_transaction_id text not null,
  transaction_status text not null,
  signature_valid boolean not null,
  payload jsonb not null,
  outcome text,
  received_at timestamptz not null default now(),
  constraint payment_events_once unique (midtrans_transaction_id, transaction_status)
);

create index payment_events_payment_id_idx on public.payment_events (payment_id);

create table public.wallets (
  user_id uuid primary key references public.profiles (id) on delete restrict,
  balance bigint not null default 0 check (balance >= 0),
  updated_at timestamptz not null default now()
);

create trigger wallets_set_updated_at
  before update on public.wallets
  for each row execute function private.set_updated_at();

create table public.payouts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete restrict,
  -- Minimum withdrawal Rp 50.000 (Langkah 0, no. 22).
  amount bigint not null check (amount >= 50000),
  destination_type text not null check (destination_type in ('bank', 'ewallet')),
  destination_name text not null check (char_length(destination_name) between 1 and 120),
  -- Masked only; UpahGo never stores full account numbers (Bab 10).
  destination_account_masked text not null check (char_length(destination_account_masked) between 4 and 40),
  status text not null default 'requested'
    check (status in ('requested', 'processing', 'paid', 'failed')),
  -- Phase 1 payouts are simulated (Langkah 0, no. 22).
  simulated boolean not null default true,
  created_at timestamptz not null default now(),
  processed_at timestamptz
);

create index payouts_user_id_idx on public.payouts (user_id);

-- Signed amounts: credit > 0, debit < 0. Sum per wallet == wallet balance.
create table public.wallet_ledger (
  id uuid primary key default gen_random_uuid(),
  wallet_user_id uuid not null references public.wallets (user_id) on delete restrict,
  job_id uuid references public.jobs (id) on delete restrict,
  application_id uuid references public.applications (id) on delete restrict,
  payout_id uuid references public.payouts (id) on delete restrict,
  entry_type text not null
    check (entry_type in ('wage_release', 'refund', 'payout', 'payout_reversal')),
  amount bigint not null check (amount <> 0),
  balance_after bigint not null check (balance_after >= 0),
  idempotency_key text not null unique,
  created_at timestamptz not null default now()
);

create index wallet_ledger_wallet_user_id_idx on public.wallet_ledger (wallet_user_id, created_at);
create index wallet_ledger_job_id_idx on public.wallet_ledger (job_id);
create index wallet_ledger_application_id_idx on public.wallet_ledger (application_id);
create index wallet_ledger_payout_id_idx on public.wallet_ledger (payout_id);

-- Every new user gets a profile and an empty wallet.
create or replace function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id) values (new.id);
  insert into public.wallets (user_id) values (new.id);
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Internal: post one ledger entry and move the wallet balance.
-- Returns false when the idempotency key was already used (no change).
-- ---------------------------------------------------------------------------
create or replace function private.post_ledger_entry(
  p_user_id uuid,
  p_amount bigint,
  p_entry_type text,
  p_idempotency_key text,
  p_job_id uuid default null,
  p_application_id uuid default null,
  p_payout_id uuid default null
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_balance bigint;
begin
  if exists (select 1 from public.wallet_ledger where idempotency_key = p_idempotency_key) then
    return false;
  end if;

  select balance into v_balance
  from public.wallets
  where user_id = p_user_id
  for update;

  if not found then
    raise exception 'wallet_not_found' using errcode = 'P0001';
  end if;

  if v_balance + p_amount < 0 then
    raise exception 'insufficient_balance' using errcode = 'P0001';
  end if;

  update public.wallets
  set balance = balance + p_amount
  where user_id = p_user_id
  returning balance into v_balance;

  insert into public.wallet_ledger (
    wallet_user_id, job_id, application_id, payout_id,
    entry_type, amount, balance_after, idempotency_key
  )
  values (
    p_user_id, p_job_id, p_application_id, p_payout_id,
    p_entry_type, p_amount, v_balance, p_idempotency_key
  );

  return true;
end;
$$;

-- Marks the job completed once no accepted slot is still holding money.
create or replace function private.complete_job_if_settled(p_job_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.applications
    where job_id = p_job_id
      and status = 'accepted'
      and work_status not in ('released', 'refunded')
  ) then
    update public.jobs
    set status = 'completed'
    where id = p_job_id and status = 'in_progress';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- 1. Midtrans notification (called by the webhook Edge Function after it
--    has checked the signature). Idempotent. BR-07 follows: once paid the
--    job is in_progress and no cancel path exists from there.
--    Returns: 'paid' | 'duplicate' | 'invalid_signature' | 'unknown_order'
--             | 'ignored' | 'needs_review'
-- ---------------------------------------------------------------------------
create or replace function private.mark_payment_paid(
  p_midtrans_order_id text,
  p_midtrans_transaction_id text,
  p_transaction_status text,
  p_signature_valid boolean,
  p_payload jsonb
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_event_id uuid;
  v_payment public.payments%rowtype;
  v_outcome text;
begin
  select * into v_payment
  from public.payments
  where midtrans_order_id = p_midtrans_order_id
  for update;

  insert into public.payment_events (
    payment_id, midtrans_order_id, midtrans_transaction_id,
    transaction_status, signature_valid, payload
  )
  values (
    v_payment.id, p_midtrans_order_id, p_midtrans_transaction_id,
    p_transaction_status, p_signature_valid, p_payload
  )
  on conflict on constraint payment_events_once do nothing
  returning id into v_event_id;

  if v_event_id is null then
    return 'duplicate';
  end if;

  if not p_signature_valid then
    v_outcome := 'invalid_signature';
  elsif v_payment.id is null then
    v_outcome := 'unknown_order';
  elsif p_transaction_status not in ('settlement', 'capture') then
    v_outcome := 'ignored';
  elsif v_payment.status = 'paid' then
    v_outcome := 'duplicate';
  elsif v_payment.status <> 'pending' then
    -- Money arrived for an expired/cancelled QRIS: an admin must look.
    v_outcome := 'needs_review';
  else
    update public.payments
    set status = 'paid', paid_at = now()
    where id = v_payment.id;

    update public.jobs
    set status = 'in_progress'
    where id = v_payment.job_id and status = 'awaiting_payment';

    update public.applications
    set work_status = 'working'
    where job_id = v_payment.job_id
      and status = 'accepted'
      and work_status = 'not_started';

    v_outcome := 'paid';
  end if;

  update public.payment_events set outcome = v_outcome where id = v_event_id;
  return v_outcome;
end;
$$;

-- ---------------------------------------------------------------------------
-- 2. Release one worker's held wage into their wallet.
--    Reasons: 'employer_confirmed' (Pekerjaan Selesai), 'auto_48h' (BR-09),
--    'admin_decision' (dispute resolved for the worker).
--    Returns: 'released' | 'already_released'
-- ---------------------------------------------------------------------------
create or replace function private.release_wage(p_application_id uuid, p_reason text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app public.applications%rowtype;
  v_payment_status text;
  v_is_green boolean;
begin
  if p_reason not in ('employer_confirmed', 'auto_48h', 'admin_decision') then
    raise exception 'invalid_reason' using errcode = 'P0001';
  end if;

  select * into v_app
  from public.applications
  where id = p_application_id
  for update;

  if not found then
    raise exception 'application_not_found' using errcode = 'P0001';
  end if;
  if v_app.work_status = 'released' then
    return 'already_released';
  end if;
  if v_app.work_status = 'refunded' then
    raise exception 'already_refunded' using errcode = 'P0001';
  end if;
  if v_app.status <> 'accepted' or v_app.work_status not in ('working', 'completed', 'no_show_claimed') then
    raise exception 'not_releasable' using errcode = 'P0001';
  end if;
  -- An open no-show claim blocks automatic release; only an admin decides.
  if v_app.work_status = 'no_show_claimed' and p_reason <> 'admin_decision' then
    raise exception 'claim_pending' using errcode = 'P0001';
  end if;

  select p.status into v_payment_status
  from public.payments p
  where p.job_id = v_app.job_id;

  if v_payment_status is distinct from 'paid' then
    raise exception 'payment_not_paid' using errcode = 'P0001';
  end if;

  perform private.post_ledger_entry(
    v_app.worker_id, v_app.agreed_wage, 'wage_release',
    'release:' || v_app.id, v_app.job_id, v_app.id, null
  );

  update public.applications
  set work_status = 'released',
      completed_at = coalesce(completed_at, now()),
      released_at = now()
  where id = v_app.id;

  select j.is_green into v_is_green from public.jobs j where j.id = v_app.job_id;

  update public.profiles
  set jobs_completed = jobs_completed + 1,
      green_jobs_completed = green_jobs_completed + case when v_is_green then 1 else 0 end
  where id = v_app.worker_id;

  perform private.complete_job_if_settled(v_app.job_id);
  return 'released';
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. Return one worker's held wage to the employer's wallet (BR-11 no-show
--    upheld). Returns: 'refunded' | 'already_refunded'
-- ---------------------------------------------------------------------------
create or replace function private.refund_wage(p_application_id uuid, p_reason text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app public.applications%rowtype;
  v_poster_id uuid;
  v_payment_status text;
begin
  if p_reason not in ('no_show_no_rebuttal', 'admin_decision') then
    raise exception 'invalid_reason' using errcode = 'P0001';
  end if;

  select * into v_app
  from public.applications
  where id = p_application_id
  for update;

  if not found then
    raise exception 'application_not_found' using errcode = 'P0001';
  end if;
  if v_app.work_status = 'refunded' then
    return 'already_refunded';
  end if;
  if v_app.work_status = 'released' then
    raise exception 'already_released' using errcode = 'P0001';
  end if;
  if v_app.status <> 'accepted' or v_app.work_status <> 'no_show_claimed' then
    raise exception 'not_refundable' using errcode = 'P0001';
  end if;

  select p.status into v_payment_status
  from public.payments p
  where p.job_id = v_app.job_id;

  if v_payment_status is distinct from 'paid' then
    raise exception 'payment_not_paid' using errcode = 'P0001';
  end if;

  select j.poster_id into v_poster_id from public.jobs j where j.id = v_app.job_id;

  perform private.post_ledger_entry(
    v_poster_id, v_app.agreed_wage, 'refund',
    'refund:' || v_app.id, v_app.job_id, v_app.id, null
  );

  update public.applications
  set work_status = 'refunded'
  where id = v_app.id;

  perform private.complete_job_if_settled(v_app.job_id);
  return 'refunded';
end;
$$;

-- ---------------------------------------------------------------------------
-- 4. Withdraw from the wallet (simulated in Phase 1).
--    BR-01: verified only. BR-12: destination name must match the KTP name.
-- ---------------------------------------------------------------------------
create or replace function private.request_payout(
  p_user_id uuid,
  p_amount bigint,
  p_destination_type text,
  p_destination_name text,
  p_destination_account_masked text
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ktp_name text;
  v_payout_id uuid;
begin
  if not private.is_active_verified(p_user_id) then
    raise exception 'not_verified' using errcode = 'P0001';
  end if;
  if p_amount is null or p_amount < 50000 then
    raise exception 'below_minimum' using errcode = 'P0001';
  end if;

  select iv.full_name_ocr into v_ktp_name
  from private.identity_verifications iv
  where iv.user_id = p_user_id and iv.status = 'verified';

  if v_ktp_name is null
     or upper(regexp_replace(trim(v_ktp_name), '\s+', ' ', 'g'))
        <> upper(regexp_replace(trim(p_destination_name), '\s+', ' ', 'g')) then
    raise exception 'name_mismatch' using errcode = 'P0001';
  end if;

  insert into public.payouts (
    user_id, amount, destination_type, destination_name, destination_account_masked
  )
  values (
    p_user_id, p_amount, p_destination_type, p_destination_name, p_destination_account_masked
  )
  returning id into v_payout_id;

  -- Raises insufficient_balance and rolls back the payout row if short.
  perform private.post_ledger_entry(
    p_user_id, -p_amount, 'payout', 'payout:' || v_payout_id, null, null, v_payout_id
  );

  return v_payout_id;
end;
$$;

revoke execute on function private.post_ledger_entry(uuid, bigint, text, text, uuid, uuid, uuid) from public, anon, authenticated;
revoke execute on function private.complete_job_if_settled(uuid) from public, anon, authenticated;
revoke execute on function private.mark_payment_paid(text, text, text, boolean, jsonb) from public, anon, authenticated;
revoke execute on function private.release_wage(uuid, text) from public, anon, authenticated;
revoke execute on function private.refund_wage(uuid, text) from public, anon, authenticated;
revoke execute on function private.request_payout(uuid, bigint, text, text, text) from public, anon, authenticated;

grant execute on function private.mark_payment_paid(text, text, text, boolean, jsonb) to service_role;
grant execute on function private.release_wage(uuid, text) to service_role;
grant execute on function private.refund_wage(uuid, text) to service_role;
grant execute on function private.request_payout(uuid, bigint, text, text, text) to service_role;

-- The worker's own withdrawal, callable from the app (always for auth.uid()).
create or replace function public.request_payout(
  p_amount bigint,
  p_destination_type text,
  p_destination_name text,
  p_destination_account_masked text
)
returns uuid
language sql
security definer
set search_path = ''
as $$
  select private.request_payout(
    (select auth.uid()), p_amount, p_destination_type,
    p_destination_name, p_destination_account_masked
  );
$$;

revoke execute on function public.request_payout(bigint, text, text, text) from public, anon;
grant execute on function public.request_payout(bigint, text, text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- RLS and grants: read-only for owners; no client writes anywhere.
-- ---------------------------------------------------------------------------
alter table public.payments enable row level security;
alter table public.payment_events enable row level security;
alter table public.wallets enable row level security;
alter table public.wallet_ledger enable row level security;
alter table public.payouts enable row level security;

revoke all on public.payments, public.payment_events, public.wallets,
  public.wallet_ledger, public.payouts
  from anon, authenticated;

grant select on public.payments, public.wallets, public.wallet_ledger, public.payouts
  to authenticated;

create policy payments_select_poster on public.payments
  for select to authenticated
  using ((select private.is_job_poster(job_id)));

create policy wallets_select_own on public.wallets
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy wallet_ledger_select_own on public.wallet_ledger
  for select to authenticated
  using (wallet_user_id = (select auth.uid()));

create policy payouts_select_own on public.payouts
  for select to authenticated
  using (user_id = (select auth.uid()));
