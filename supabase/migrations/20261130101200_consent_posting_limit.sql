-- Explicit consent for personal data, and the BR-06 posting restriction.
-- PRD Bab 10 (Privasi, UU PDP: persetujuan eksplisit); BR-06.

-- When the user agreed to KTP/selfie and profile processing (before the
-- KTP photo is taken).
alter table public.profiles add column data_consent_at timestamptz;
grant update (data_consent_at) on public.profiles to authenticated;

-- ---------------------------------------------------------------------------
-- BR-06: an employer whose job is cancelled without payment more than 3
-- times in 30 days cannot post for 7 days. Counts the QRIS expiring
-- ('unpaid_qris', Milestone 8) and the employer cancelling while the job
-- waits for payment ('cancelled_before_payment'), so cancelling by hand is
-- not a way around the rule.
-- ---------------------------------------------------------------------------
create or replace function private.jobs_after_unpaid_cancel()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (
    select count(*) from public.jobs j
    where j.poster_id = new.poster_id
      and j.status = 'cancelled'
      and j.cancel_reason in ('unpaid_qris', 'cancelled_before_payment')
      and j.updated_at > now() - interval '30 days'
  ) > 3 and not private.is_posting_restricted(new.poster_id) then
    insert into public.posting_restrictions (user_id, reason, restricted_until)
    values (new.poster_id, 'unpaid_qris', now() + interval '7 days');
  end if;
  return null;
end;
$$;

create trigger jobs_after_unpaid_cancel
  after update of status on public.jobs
  for each row
  when (old.status = 'awaiting_payment' and new.status = 'cancelled'
    and new.cancel_reason in ('unpaid_qris', 'cancelled_before_payment'))
  execute function private.jobs_after_unpaid_cancel();

-- cancel_job now records why, so BR-06 can count it.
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

  update public.payments set status = 'expired'
  where job_id = p_job_id and status = 'pending';
end;
$$;
