-- Milestone 8-10 (non-AI parts): QRIS payments, auto release, reminders,
-- no-show penalty, in-app notifications, and the admin functions.
-- PRD 7.4, 7.5, 7.7, 7.8, Bab 4 (admin), Bab 13; BR-04, BR-05, BR-09,
-- BR-10, BR-11. Needs pg_cron (enabled in 20261130101000).

-- ===========================================================================
-- 1. Payments
-- ===========================================================================

-- BR-04 trap: a worker leaving before payment closes the pending
-- QRIS and reopens the job, so a later QRIS for the same job must be
-- possible. One live (pending or paid) payment per job instead of one ever.
alter table public.payments drop constraint payments_job_id_key;
create unique index payments_one_live_per_job
  on public.payments (job_id) where status in ('pending', 'paid');
create index payments_job_id_idx on public.payments (job_id);

alter table public.payments drop constraint payments_status_check;
alter table public.payments
  add constraint payments_status_check
  check (status in ('pending', 'paid', 'expired', 'refunded', 'cancelled'));

-- A worker leaving or the employer cancelling closes the QRIS as
-- 'cancelled' (not 'expired': only an unpaid timeout is BR-05).
create or replace function public.withdraw_application(p_application_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app public.applications%rowtype;
  v_status text;
begin
  select * into v_app from public.applications where id = p_application_id for update;
  if not found or v_app.worker_id <> (select auth.uid()) then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  select status into v_status from public.jobs where id = v_app.job_id for update;
  if v_app.status not in ('submitted', 'accepted') or v_status not in ('open', 'awaiting_payment') then
    raise exception 'not_allowed' using errcode = 'P0001';
  end if;

  update public.applications set status = 'withdrawn', needs_wage_reconfirm = false
  where id = v_app.id;
  update public.payments set status = 'cancelled'
  where job_id = v_app.job_id and status = 'pending';
  perform private.refresh_job_slots(v_app.job_id);
end;
$$;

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
  set status = 'cancelled',
      cancel_reason = case when v_job.status = 'awaiting_payment'
        then 'cancelled_before_payment' else 'poster_cancelled' end
  where id = p_job_id;

  update public.payments set status = 'cancelled'
  where job_id = p_job_id and status = 'pending';
end;
$$;

-- Called by the create-qris Edge Function (service role) before it asks
-- Midtrans for a QRIS. Returns the live payment if one exists, otherwise a
-- new pending row. Amount = the agreed wages of the accepted workers
-- (BR-02; service fee Rp 0).
create or replace function public.prepare_payment(p_user_id uuid, p_job_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job public.jobs%rowtype;
  v_payment public.payments%rowtype;
  v_amount bigint;
begin
  select * into v_job from public.jobs where id = p_job_id for update;
  if not found or v_job.poster_id <> p_user_id then
    raise exception 'not_found' using errcode = 'P0001';
  end if;

  select * into v_payment from public.payments
  where job_id = p_job_id and status in ('pending', 'paid');
  if found then
    return jsonb_build_object('payment_id', v_payment.id, 'order_id', v_payment.midtrans_order_id,
      'amount', v_payment.total_amount, 'status', v_payment.status,
      'qr_url', v_payment.qris_string, 'expires_at', v_payment.expires_at, 'existing', true);
  end if;

  if v_job.status <> 'awaiting_payment' then
    raise exception 'not_awaiting_payment' using errcode = 'P0001';
  end if;

  select coalesce(sum(agreed_wage), 0) into v_amount from public.applications
  where job_id = p_job_id and status = 'accepted' and not needs_wage_reconfirm;
  if v_amount <= 0 then
    raise exception 'not_awaiting_payment' using errcode = 'P0001';
  end if;

  insert into public.payments (job_id, total_amount, midtrans_order_id, expires_at)
  values (p_job_id, v_amount,
    'UPG-' || replace(gen_random_uuid()::text, '-', ''),
    now() + interval '10 minutes')
  returning * into v_payment;

  return jsonb_build_object('payment_id', v_payment.id, 'order_id', v_payment.midtrans_order_id,
    'amount', v_payment.total_amount, 'status', v_payment.status,
    'qr_url', null, 'expires_at', v_payment.expires_at, 'existing', false);
end;
$$;

-- Stores the QR image URL from Midtrans, or drops the row if the charge
-- failed (so the employer can try again within the same job state).
create or replace function public.finish_payment(p_payment_id uuid, p_qr_url text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_qr_url is null then
    delete from public.payments where id = p_payment_id and status = 'pending';
  else
    update public.payments set qris_string = p_qr_url where id = p_payment_id;
  end if;
end;
$$;

-- Webhook and polling entry point (service role) after the Edge Function
-- verified the notification. 'expire' closes the QRIS and cancels the job
-- (BR-05); settlement goes through the tested mark_payment_paid.
create or replace function public.record_midtrans_status(
  p_order_id text,
  p_transaction_id text,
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
  v_outcome text;
begin
  v_outcome := private.mark_payment_paid(p_order_id, p_transaction_id,
    p_transaction_status, p_signature_valid, p_payload);
  if v_outcome = 'ignored' and p_signature_valid
     and p_transaction_status in ('expire', 'deny', 'cancel') then
    perform private.expire_payment(p_order_id);
    v_outcome := 'expired';
  end if;
  return v_outcome;
end;
$$;

-- BR-05: unpaid QRIS -> job cancelled, never re-issued. BR-06 counts it.
create or replace function private.expire_payment(p_order_id text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job_id uuid;
begin
  update public.payments set status = 'expired'
  where midtrans_order_id = p_order_id and status = 'pending'
  returning job_id into v_job_id;

  if v_job_id is not null then
    update public.jobs
    set status = 'cancelled', cancel_reason = 'unpaid_qris'
    where id = v_job_id and status = 'awaiting_payment';
  end if;
end;
$$;

-- Backstop when no notification arrives: pending QRIS past expires_at
-- (plus a minute of grace for a late settlement notification).
create or replace function private.expire_overdue_payments()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order text;
begin
  for v_order in
    select midtrans_order_id from public.payments
    where status = 'pending' and expires_at < now() - interval '1 minute'
  loop
    perform private.expire_payment(v_order);
  end loop;
end;
$$;

revoke execute on function public.prepare_payment(uuid, uuid) from public, anon, authenticated;
revoke execute on function public.finish_payment(uuid, text) from public, anon, authenticated;
revoke execute on function public.record_midtrans_status(text, text, text, boolean, jsonb) from public, anon, authenticated;
revoke execute on function private.expire_payment(text) from public, anon, authenticated;
revoke execute on function private.expire_overdue_payments() from public, anon, authenticated;
grant execute on function public.prepare_payment(uuid, uuid) to service_role;
grant execute on function public.finish_payment(uuid, text) to service_role;
grant execute on function public.record_midtrans_status(text, text, text, boolean, jsonb) to service_role;

-- Accepted workers may see that the wage is held (PRD 7.4: "upah sudah aman").
create policy payments_select_accepted_worker on public.payments
  for select to authenticated
  using ((select private.is_accepted_worker(job_id)));

select cron.schedule('expire-overdue-payments', '* * * * *',
  $$select private.expire_overdue_payments()$$);

-- ===========================================================================
-- 2. Auto release after 48 hours (BR-09, BR-10) and reminders (PRD 7.5)
-- ===========================================================================

-- An open report by the employer about this worker or job also holds the
-- wage (PRD 7.5: "tidak mengajukan laporan"); a no-show claim already does.
create or replace function private.auto_release_wages()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app_id uuid;
begin
  for v_app_id in
    select a.id
    from public.applications a
    join public.jobs j on j.id = a.job_id
    where j.status = 'in_progress'
      and a.status = 'accepted'
      and a.work_status in ('working', 'completed')
      and j.end_at + interval '48 hours' <= now()
      and not exists (
        select 1 from public.reports r
        where r.reporter_id = j.poster_id
          and r.status in ('open', 'in_review')
          and ((r.target_type = 'user' and r.target_id = a.worker_id)
            or (r.target_type = 'job' and r.target_id = j.id))
      )
  loop
    perform private.release_wage(v_app_id, 'auto_48h');
  end loop;
end;
$$;

revoke execute on function private.auto_release_wages() from public, anon, authenticated;
select cron.schedule('auto-release-wages', '*/10 * * * *',
  $$select private.auto_release_wages()$$);

-- ===========================================================================
-- 3. No-show penalty (Bab 13: "penalti, pembatasan akun"). The PRD gives no
--    numbers; proposal to confirm with the team: 2 upheld claims within 30
--    days -> no new applications for 7 days.
-- ===========================================================================
create table public.apply_restrictions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  reason text not null check (reason in ('no_show')),
  restricted_until timestamptz not null,
  created_at timestamptz not null default now()
);

create index apply_restrictions_user_id_idx
  on public.apply_restrictions (user_id, restricted_until);

alter table public.apply_restrictions enable row level security;
revoke all on public.apply_restrictions from anon, authenticated;
grant select on public.apply_restrictions to authenticated;
create policy apply_restrictions_select_own on public.apply_restrictions
  for select to authenticated using (user_id = (select auth.uid()));

create or replace function private.no_show_after_upheld()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_worker uuid;
begin
  select a.worker_id into v_worker from public.applications a where a.id = new.application_id;
  if (
    select count(*) from public.no_show_claims c
    join public.applications a on a.id = c.application_id
    where a.worker_id = v_worker and c.status = 'upheld'
      and c.decided_at > now() - interval '30 days'
  ) >= 2 and not exists (
    select 1 from public.apply_restrictions r
    where r.user_id = v_worker and r.restricted_until > now()
  ) then
    insert into public.apply_restrictions (user_id, reason, restricted_until)
    values (v_worker, 'no_show', now() + interval '7 days');
  end if;
  return null;
end;
$$;

create trigger no_show_after_upheld
  after update of status on public.no_show_claims
  for each row when (new.status = 'upheld' and old.status is distinct from 'upheld')
  execute function private.no_show_after_upheld();

-- apply_to_job with the restriction check added (rest unchanged).
create or replace function public.apply_to_job(p_job_id uuid, p_cv jsonb)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_job public.jobs%rowtype;
  v_id uuid;
begin
  if v_user is null or not private.is_active_verified(v_user) then
    raise exception 'not_verified' using errcode = 'P0001';
  end if;
  if exists (
    select 1 from public.apply_restrictions r
    where r.user_id = v_user and r.restricted_until > now()
  ) then
    raise exception 'apply_restricted' using errcode = 'P0001';
  end if;
  select * into v_job from public.jobs where id = p_job_id for update;
  if not found or v_job.status <> 'open' or v_job.moderation_status <> 'approved'
     or v_job.start_at <= now() then
    raise exception 'job_closed' using errcode = 'P0001';
  end if;
  if v_job.poster_id = v_user then
    raise exception 'own_job' using errcode = 'P0001';
  end if;
  if jsonb_typeof(p_cv) <> 'object' or pg_column_size(p_cv) > 20000 then
    raise exception 'invalid_cv' using errcode = 'P0001';
  end if;

  insert into public.applications (job_id, worker_id, cv_snapshot, agreed_wage)
  values (p_job_id, v_user, p_cv, v_job.wage_per_worker)
  on conflict (job_id, worker_id) do update
    set cv_snapshot = excluded.cv_snapshot,
        agreed_wage = excluded.agreed_wage,
        status = 'submitted',
        needs_wage_reconfirm = false
    where public.applications.status = 'withdrawn'
  returning id into v_id;

  if v_id is null then
    raise exception 'already_applied' using errcode = 'P0001';
  end if;
  return v_id;
end;
$$;

-- ===========================================================================
-- 4. In-app notifications (PRD 7.8). Text lives in the app (ARB); rows carry
--    a kind and parameters. Push delivery (FCM) reads the same rows once a
--    Firebase project exists.
-- ===========================================================================
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null check (kind in (
    'application_new', 'application_accepted', 'application_rejected',
    'chat_message', 'wage_offer', 'wage_offer_answered',
    'qris_ready', 'payment_paid', 'job_cancelled',
    'work_done', 'wage_released', 'wage_refunded',
    'review_received', 'report_resolved',
    'no_show_claimed', 'reminder_complete'
  )),
  job_id uuid references public.jobs (id) on delete cascade,
  params jsonb not null default '{}'::jsonb,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create index notifications_user_idx on public.notifications (user_id, created_at desc);
create index notifications_job_id_idx on public.notifications (job_id);

alter table public.notifications enable row level security;
revoke all on public.notifications from anon, authenticated;
grant select on public.notifications to authenticated;
grant update (read_at) on public.notifications to authenticated;
create policy notifications_select_own on public.notifications
  for select to authenticated using (user_id = (select auth.uid()));
create policy notifications_update_own on public.notifications
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

alter publication supabase_realtime add table public.notifications;

create or replace function private.notify(
  p_user_id uuid, p_kind text, p_job_id uuid, p_params jsonb default '{}'::jsonb
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.notifications (user_id, kind, job_id, params)
  values (p_user_id, p_kind, p_job_id, coalesce(p_params, '{}'::jsonb));
$$;

revoke execute on function private.notify(uuid, text, uuid, jsonb) from public, anon, authenticated;

-- Applications: new, accepted, rejected, work released/refunded.
create or replace function private.notify_application_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job public.jobs%rowtype;
begin
  select * into v_job from public.jobs where id = new.job_id;
  if tg_op = 'INSERT' or (old.status = 'withdrawn' and new.status = 'submitted') then
    perform private.notify(v_job.poster_id, 'application_new', v_job.id,
      jsonb_build_object('job_title', v_job.title));
  elsif new.status is distinct from old.status and new.status = 'accepted' then
    perform private.notify(new.worker_id, 'application_accepted', v_job.id,
      jsonb_build_object('job_title', v_job.title));
  elsif new.status is distinct from old.status and new.status = 'rejected' then
    perform private.notify(new.worker_id, 'application_rejected', v_job.id,
      jsonb_build_object('job_title', v_job.title));
  elsif new.work_status is distinct from old.work_status then
    if new.work_status = 'released' then
      perform private.notify(new.worker_id, 'wage_released', v_job.id,
        jsonb_build_object('job_title', v_job.title, 'amount', new.agreed_wage));
    elsif new.work_status = 'refunded' then
      perform private.notify(v_job.poster_id, 'wage_refunded', v_job.id,
        jsonb_build_object('job_title', v_job.title, 'amount', new.agreed_wage));
    elsif new.work_status = 'no_show_claimed' then
      perform private.notify(new.worker_id, 'no_show_claimed', v_job.id,
        jsonb_build_object('job_title', v_job.title));
    end if;
  end if;
  return null;
end;
$$;

create trigger applications_notify
  after insert or update on public.applications
  for each row execute function private.notify_application_change();

-- Jobs: slots full (QRIS ready), paid, cancelled.
create or replace function private.notify_job_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_worker uuid;
begin
  if new.status = old.status then
    return null;
  end if;
  if new.status = 'awaiting_payment' then
    perform private.notify(new.poster_id, 'qris_ready', new.id,
      jsonb_build_object('job_title', new.title, 'amount', new.total_wage));
  elsif new.status = 'in_progress' then
    for v_worker in
      select worker_id from public.applications where job_id = new.id and status = 'accepted'
    loop
      perform private.notify(v_worker, 'payment_paid', new.id,
        jsonb_build_object('job_title', new.title));
    end loop;
  elsif new.status = 'cancelled' then
    for v_worker in
      select worker_id from public.applications
      where job_id = new.id and status in ('submitted', 'accepted')
    loop
      perform private.notify(v_worker, 'job_cancelled', new.id,
        jsonb_build_object('job_title', new.title));
    end loop;
  elsif new.status = 'completed' then
    perform private.notify(new.poster_id, 'work_done', new.id,
      jsonb_build_object('job_title', new.title));
  end if;
  return null;
end;
$$;

create trigger jobs_notify
  after update of status on public.jobs
  for each row execute function private.notify_job_change();

-- Chat: messages and wage offers to the other person.
create or replace function private.notify_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_thread public.chat_threads%rowtype;
  v_to uuid;
begin
  select * into v_thread from public.chat_threads where id = new.thread_id;
  v_to := case when new.sender_id = v_thread.employer_id
    then v_thread.worker_id else v_thread.employer_id end;
  if tg_op = 'INSERT' then
    perform private.notify(v_to,
      case when new.kind = 'wage_offer' then 'wage_offer' else 'chat_message' end,
      v_thread.job_id,
      jsonb_build_object('thread_id', new.thread_id, 'amount', new.offered_wage));
  elsif new.offer_status is distinct from old.offer_status and new.offer_status <> 'pending' then
    perform private.notify(new.sender_id, 'wage_offer_answered', v_thread.job_id,
      jsonb_build_object('thread_id', new.thread_id, 'accepted', new.offer_status = 'accepted'));
  end if;
  return null;
end;
$$;

create trigger messages_notify
  after insert or update of offer_status on public.messages
  for each row execute function private.notify_message();

-- Reviews: tell the reviewee once it is visible (both reviewed) or now.
create or replace function private.notify_review()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.notify(new.reviewee_id, 'review_received', new.job_id, '{}'::jsonb);
  return null;
end;
$$;

create trigger reviews_notify
  after insert on public.reviews
  for each row execute function private.notify_review();

-- Reminders to press "Pekerjaan Selesai": 24 h and 4 h before the 48-hour
-- auto release (PRD 7.5). Sent once each.
create or replace function private.send_completion_reminders()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job public.jobs%rowtype;
  v_hours integer;
begin
  foreach v_hours in array array[24, 4] loop
    for v_job in
      select j.* from public.jobs j
      where j.status = 'in_progress'
        and j.end_at + interval '48 hours' - make_interval(hours => v_hours) <= now()
        and j.end_at + interval '48 hours' > now()
        and exists (
          select 1 from public.applications a
          where a.job_id = j.id and a.status = 'accepted'
            and a.work_status in ('working', 'completed')
        )
        and not exists (
          select 1 from public.notifications n
          where n.job_id = j.id and n.kind = 'reminder_complete'
            and n.params ->> 'hours' = v_hours::text
        )
    loop
      perform private.notify(v_job.poster_id, 'reminder_complete', v_job.id,
        jsonb_build_object('job_title', v_job.title, 'hours', v_hours));
    end loop;
  end loop;
end;
$$;

revoke execute on function private.send_completion_reminders() from public, anon, authenticated;
select cron.schedule('completion-reminders', '*/10 * * * *',
  $$select private.send_completion_reminders()$$);

-- ===========================================================================
-- 5. Admin (Bab 4: verification, reports, disputes). Only profiles with
--    is_admin = true; every function checks it. Actions land in audit_logs
--    through the existing status triggers.
-- ===========================================================================
create or replace function private.require_admin()
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.profiles
    where id = (select auth.uid()) and is_admin and account_status = 'active'
  ) then
    raise exception 'not_admin' using errcode = 'P0001';
  end if;
end;
$$;

revoke execute on function private.require_admin() from public, anon, authenticated;

-- Admins read KTP/selfie files for manual review (Bab 10: limited access).
create policy ktp_select_admin on storage.objects
  for select to authenticated
  using (
    bucket_id in ('ktp', 'report-evidence')
    and exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid()) and p.is_admin
    )
  );

create or replace function public.admin_pending_verifications()
returns table (
  user_id uuid, full_name text, birth_date date,
  ktp_image_path text, selfie_image_path text, created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_admin();
  return query
    select iv.user_id, iv.full_name_ocr, iv.birth_date,
      iv.ktp_image_path, iv.selfie_image_path, iv.created_at
    from private.identity_verifications iv
    where iv.status = 'pending_review'
    order by iv.created_at;
end;
$$;

-- Approve, or reject (BR-01: rejected users cannot use the app).
create or replace function public.admin_decide_verification(p_user_id uuid, p_approve boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status text := case when p_approve then 'verified' else 'rejected' end;
begin
  perform private.require_admin();
  update private.identity_verifications
  set status = v_status, reviewed_by = (select auth.uid()), reviewed_at = now()
  where user_id = p_user_id and status = 'pending_review';
  if not found then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  update public.profiles set verification_status = v_status where id = p_user_id;
end;
$$;

create or replace function public.admin_held_jobs()
returns table (
  job_id uuid, title text, description text, poster_name text,
  moderation_note text, created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_admin();
  return query
    select j.id, j.title, j.description, p.full_name, j.moderation_note, j.created_at
    from public.jobs j join public.profiles p on p.id = j.poster_id
    where j.moderation_status = 'pending_review' and j.status = 'open'
    order by j.created_at;
end;
$$;

create or replace function public.admin_moderate_job(p_job_id uuid, p_approve boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_admin();
  update public.jobs
  set moderation_status = case when p_approve then 'approved' else 'rejected' end
  where id = p_job_id and moderation_status = 'pending_review';
  if not found then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
end;
$$;

create or replace function public.admin_open_reports()
returns table (
  report_id uuid, reporter_name text, target_type text, target_id uuid,
  target_label text, category text, description text,
  evidence_paths text[], created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_admin();
  return query
    select r.id, rp.full_name, r.target_type, r.target_id,
      case r.target_type
        when 'job' then (select j.title from public.jobs j where j.id = r.target_id)
        when 'user' then (select p.full_name from public.profiles p where p.id = r.target_id)
        else null end,
      r.category, r.description, r.evidence_paths, r.created_at
    from public.reports r join public.profiles rp on rp.id = r.reporter_id
    where r.status in ('open', 'in_review')
    order by r.created_at;
end;
$$;

-- PRD 7.7: warning, lower visibility, suspend, ban, or dismiss; the
-- reporter is told the outcome.
create or replace function public.admin_resolve_report(
  p_report_id uuid, p_action text, p_note text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_report public.reports%rowtype;
  v_user uuid;
begin
  perform private.require_admin();
  if p_action not in ('none', 'warning', 'visibility_reduced', 'suspended', 'banned') then
    raise exception 'invalid_action' using errcode = 'P0001';
  end if;
  select * into v_report from public.reports where id = p_report_id for update;
  if not found or v_report.status not in ('open', 'in_review') then
    raise exception 'not_found' using errcode = 'P0001';
  end if;

  update public.reports
  set status = case when p_action = 'none' then 'dismissed' else 'actioned' end,
      action_taken = p_action,
      resolution_note = nullif(trim(p_note), ''),
      resolved_by = (select auth.uid()),
      resolved_at = now()
  where id = p_report_id;

  -- The person concerned: the reported user, or the poster of the job.
  v_user := case v_report.target_type
    when 'user' then v_report.target_id
    when 'job' then (select j.poster_id from public.jobs j where j.id = v_report.target_id)
    else (select m.sender_id from public.messages m where m.id = v_report.target_id) end;

  if p_action in ('suspended', 'banned') and v_user is not null then
    update public.profiles set account_status = p_action where id = v_user;
  end if;
  if v_report.target_type = 'job' then
    if p_action in ('visibility_reduced', 'suspended', 'banned') then
      update public.jobs set moderation_status = 'rejected' where id = v_report.target_id;
    elsif p_action in ('none', 'warning') then
      -- A job hidden by reports comes back when the report is not upheld.
      update public.jobs set moderation_status = 'approved', moderation_note = null
      where id = v_report.target_id and moderation_note = 'reported';
    end if;
  end if;

  perform private.notify(v_report.reporter_id, 'report_resolved', null,
    jsonb_build_object('action', p_action));
end;
$$;

-- Rebutted no-show claims (BR-11): the admin decides for the worker
-- (wage released) or the employer (wage refunded).
create or replace function public.admin_open_claims()
returns table (
  claim_id uuid, job_title text, worker_name text, employer_name text,
  rebuttal_text text, rebuttal_evidence_paths text[], claimed_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_admin();
  return query
    select c.id, j.title, w.full_name, e.full_name,
      c.rebuttal_text, c.rebuttal_evidence_paths, c.claimed_at
    from public.no_show_claims c
    join public.applications a on a.id = c.application_id
    join public.jobs j on j.id = a.job_id
    join public.profiles w on w.id = a.worker_id
    join public.profiles e on e.id = c.claimed_by
    where c.status = 'rebutted'
    order by c.claimed_at;
end;
$$;

create or replace function public.admin_decide_claim(p_claim_id uuid, p_uphold boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_claim public.no_show_claims%rowtype;
begin
  perform private.require_admin();
  select * into v_claim from public.no_show_claims where id = p_claim_id for update;
  if not found or v_claim.status <> 'rebutted' then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  if p_uphold then
    perform private.refund_wage(v_claim.application_id, 'admin_decision');
  else
    perform private.release_wage(v_claim.application_id, 'admin_decision');
  end if;
  update public.no_show_claims
  set status = case when p_uphold then 'upheld' else 'dismissed' end,
      decided_by = (select auth.uid()), decided_at = now()
  where id = p_claim_id;
end;
$$;

-- PRD Bab 14 metrics and the 7.9 green impact indicators.
create or replace function public.admin_metrics()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_admin();
  return jsonb_build_object(
    'verified_users', (select count(*) from public.profiles where verification_status = 'verified'),
    'jobs_posted', (select count(*) from public.jobs where status <> 'draft'),
    'jobs_filled', (select count(*) from public.jobs where status in ('in_progress', 'completed')),
    'green_jobs_filled', (select count(*) from public.jobs
      where is_green and status in ('in_progress', 'completed')),
    'green_workers', (select count(*) from public.profiles where green_jobs_completed > 0),
    'payments_paid', (select count(*) from public.payments where status = 'paid'),
    'payments_expired', (select count(*) from public.payments where status = 'expired'),
    'no_show_claims', (select count(*) from public.no_show_claims),
    'reports_total', (select count(*) from public.reports),
    'reports_resolved_48h', (select count(*) from public.reports
      where resolved_at is not null and resolved_at <= created_at + interval '48 hours'),
    'rating_avg', (select round(avg(rating), 2) from public.reviews where visible_at <= now())
  );
end;
$$;

do $$
declare
  v_fn text;
begin
  foreach v_fn in array array[
    'public.admin_pending_verifications()',
    'public.admin_decide_verification(uuid, boolean)',
    'public.admin_held_jobs()',
    'public.admin_moderate_job(uuid, boolean)',
    'public.admin_open_reports()',
    'public.admin_resolve_report(uuid, text, text)',
    'public.admin_open_claims()',
    'public.admin_decide_claim(uuid, boolean)',
    'public.admin_metrics()'
  ] loop
    execute format('revoke execute on function %s from public, anon', v_fn);
    execute format('grant execute on function %s to authenticated', v_fn);
  end loop;
end;
$$;
