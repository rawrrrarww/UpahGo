-- No-show claims, cancelling and expiring jobs, deleting an account.
-- PRD 7.2 (Dibatalkan / Kedaluwarsa), Bab 10 (Privasi, UU PDP); BR-07, BR-11.
-- Needs pg_cron (enabled in 20261130101000).

-- ---------------------------------------------------------------------------
-- 1. No-show claims (BR-11). The employer claims, the worker has 24 hours to
--    rebut. No rebuttal: the wage goes back to the employer. Rebuttal: an
--    admin decides (no-show claims stay open for the admin).
-- ---------------------------------------------------------------------------
create or replace function public.claim_no_show(p_application_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app public.applications%rowtype;
  v_job public.jobs%rowtype;
  v_id uuid;
begin
  select * into v_app from public.applications where id = p_application_id for update;
  if not found then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  select * into v_job from public.jobs where id = v_app.job_id;
  if v_job.poster_id <> (select auth.uid()) then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  -- Only on a paid, started job, for a worker whose wage is still held.
  if v_job.status <> 'in_progress' or v_job.start_at > now()
     or v_app.status <> 'accepted' or v_app.work_status not in ('working', 'completed') then
    raise exception 'not_claimable' using errcode = 'P0001';
  end if;

  insert into public.no_show_claims (application_id, claimed_by)
  values (v_app.id, v_job.poster_id)
  returning id into v_id;

  update public.applications set work_status = 'no_show_claimed' where id = v_app.id;
  return v_id;
end;
$$;

revoke execute on function public.claim_no_show(uuid) from public, anon;
grant execute on function public.claim_no_show(uuid) to authenticated;

-- Evidence photos reuse the private report-evidence bucket ("<user_id>/...").
create or replace function public.rebut_no_show(
  p_claim_id uuid,
  p_text text,
  p_evidence_paths text[] default '{}'
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_claim public.no_show_claims%rowtype;
  v_worker uuid;
  v_path text;
begin
  select * into v_claim from public.no_show_claims where id = p_claim_id for update;
  if not found then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  select a.worker_id into v_worker from public.applications a where a.id = v_claim.application_id;
  if v_worker is distinct from (select auth.uid()) then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  if v_claim.status <> 'open' or v_claim.rebuttal_deadline <= now() then
    raise exception 'rebuttal_closed' using errcode = 'P0001';
  end if;
  if coalesce(trim(p_text), '') = '' then
    raise exception 'missing_fields' using errcode = 'P0001';
  end if;
  foreach v_path in array coalesce(p_evidence_paths, '{}') loop
    if split_part(v_path, '/', 1) <> v_worker::text then
      raise exception 'invalid_evidence' using errcode = 'P0001';
    end if;
  end loop;

  update public.no_show_claims
  set rebuttal_text = trim(p_text),
      rebuttal_evidence_paths = coalesce(p_evidence_paths, '{}'),
      rebutted_at = now(),
      status = 'rebutted'
  where id = v_claim.id;
end;
$$;

revoke execute on function public.rebut_no_show(uuid, text, text[]) from public, anon;
grant execute on function public.rebut_no_show(uuid, text, text[]) to authenticated;

-- Claims past the 24-hour deadline without a rebuttal are upheld.
create or replace function private.settle_no_show_claims()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_claim public.no_show_claims%rowtype;
begin
  for v_claim in
    select * from public.no_show_claims
    where status = 'open' and rebuttal_deadline <= now()
    for update skip locked
  loop
    perform private.refund_wage(v_claim.application_id, 'no_show_no_rebuttal');
    update public.no_show_claims
    set status = 'upheld', decided_at = now()
    where id = v_claim.id;
  end loop;
end;
$$;

revoke execute on function private.settle_no_show_claims() from public, anon, authenticated;

select cron.schedule(
  'settle-no-show-claims',
  '*/15 * * * *',
  $$select private.settle_no_show_claims()$$
);

-- ---------------------------------------------------------------------------
-- 2. Cancelling and expiring jobs (PRD 7.2). A paid job cannot be
--    cancelled (BR-07). An unpaid QRIS of a cancelled job is closed.
-- ---------------------------------------------------------------------------
create or replace function public.cancel_job(p_job_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job public.jobs%rowtype;
begin
  select * into v_job from public.jobs where id = p_job_id for update;
  if not found or v_job.poster_id <> (select auth.uid()) then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  if v_job.status not in ('draft', 'open', 'awaiting_payment') then
    raise exception 'not_cancellable' using errcode = 'P0001';
  end if;

  update public.jobs
  set status = 'cancelled', cancel_reason = 'poster_cancelled'
  where id = p_job_id;

  update public.payments set status = 'expired'
  where job_id = p_job_id and status = 'pending';
end;
$$;

revoke execute on function public.cancel_job(uuid) from public, anon;
grant execute on function public.cancel_job(uuid) to authenticated;

-- Open jobs whose start time passed without filling every slot.
create or replace function private.expire_unfilled_jobs()
returns void
language sql
security definer
set search_path = ''
as $$
  update public.jobs
  set status = 'expired'
  where status = 'open' and start_at <= now();
$$;

revoke execute on function private.expire_unfilled_jobs() from public, anon, authenticated;

select cron.schedule(
  'expire-unfilled-jobs',
  '*/15 * * * *',
  $$select private.expire_unfilled_jobs()$$
);

-- ---------------------------------------------------------------------------
-- 3. Deleting an account (Bab 10, UU PDP: the right to erase). Money and
--    transaction rows must stay intact, so the account is anonymised instead
--    of removed: personal data is erased, jobs, applications, and the ledger
--    keep their ids. Allowed only with an empty wallet and no running work.
--    Called by the delete-account Edge Function, which also deletes the KTP
--    files and soft-deletes the auth user.
-- ---------------------------------------------------------------------------
alter table public.profiles drop constraint profiles_account_status_check;
alter table public.profiles
  add constraint profiles_account_status_check
  check (account_status in ('active', 'suspended', 'banned', 'deleted'));

-- What blocks deletion, or null when the account can be deleted.
create or replace function public.account_deletion_blocker()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when exists (
      select 1 from public.wallets w
      where w.user_id = (select auth.uid()) and w.balance > 0
    ) then 'balance_not_empty'
    when exists (
      select 1 from public.jobs j
      where j.poster_id = (select auth.uid())
        and j.status in ('awaiting_payment', 'in_progress')
    ) or exists (
      select 1 from public.applications a
      join public.jobs j on j.id = a.job_id
      where a.worker_id = (select auth.uid())
        and a.status = 'accepted'
        and (j.status in ('awaiting_payment', 'in_progress')
          or a.work_status in ('working', 'completed', 'no_show_claimed'))
    ) then 'work_in_progress'
  end;
$$;

revoke execute on function public.account_deletion_blocker() from public, anon;
grant execute on function public.account_deletion_blocker() to authenticated;

-- Service role only. Returns the KTP/selfie paths for the caller to delete.
create or replace function public.anonymize_account(p_user_id uuid)
returns text[]
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_balance bigint;
  v_paths text[];
begin
  select balance into v_balance from public.wallets where user_id = p_user_id for update;
  if coalesce(v_balance, 0) > 0 then
    raise exception 'balance_not_empty' using errcode = 'P0001';
  end if;
  if exists (
    select 1 from public.jobs j
    where j.poster_id = p_user_id and j.status in ('awaiting_payment', 'in_progress')
  ) or exists (
    select 1 from public.applications a
    join public.jobs j on j.id = a.job_id
    where a.worker_id = p_user_id and a.status = 'accepted'
      and (j.status in ('awaiting_payment', 'in_progress')
        or a.work_status in ('working', 'completed', 'no_show_claimed'))
  ) then
    raise exception 'work_in_progress' using errcode = 'P0001';
  end if;

  -- Open jobs close; waiting applications are withdrawn.
  update public.jobs set status = 'cancelled', cancel_reason = 'account_deleted'
  where poster_id = p_user_id and status in ('draft', 'open');
  update public.applications set status = 'withdrawn', needs_wage_reconfirm = false
  where worker_id = p_user_id and status in ('submitted', 'accepted');

  delete from public.skills where user_id = p_user_id;
  delete from public.experiences where user_id = p_user_id;
  delete from public.certifications where user_id = p_user_id;
  delete from public.profile_locations where user_id = p_user_id;
  delete from public.profile_demographics where user_id = p_user_id;
  delete from public.device_tokens where user_id = p_user_id;
  delete from public.job_dismissals where user_id = p_user_id;
  delete from public.ai_conversations where user_id = p_user_id;

  select array_remove(array[iv.ktp_image_path, iv.selfie_image_path], null)
  into v_paths
  from private.identity_verifications iv
  where iv.user_id = p_user_id;

  -- The NIK hash is replaced so the same NIK may register again later.
  update private.identity_verifications
  set nik_hash = 'deleted:' || p_user_id,
      full_name_ocr = '',
      ktp_image_path = null,
      selfie_image_path = null,
      ktp_deleted_at = now()
  where user_id = p_user_id;

  update public.profiles
  set full_name = '',
      district_name = null,
      about = null,
      education_level = null,
      green_interest = false,
      account_status = 'deleted'
  where id = p_user_id;

  return coalesce(v_paths, '{}');
end;
$$;

revoke execute on function public.anonymize_account(uuid) from public, anon, authenticated;
grant execute on function public.anonymize_account(uuid) to service_role;
