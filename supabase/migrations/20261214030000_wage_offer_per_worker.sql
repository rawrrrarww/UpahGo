-- A wage offer accepted in chat is a deal with that one worker (team decision
-- 2026-12-14, replaces Langkah 0 decision 26). The job's wage_per_worker stays
-- the posted wage for everyone else. Payment (prepare_payment) and release
-- already use each application's agreed_wage, so the total paid is the sum of
-- the individual deals.

-- The wage this worker agreed with the employer in chat for this job, if any.
create or replace function private.negotiated_wage(p_job_id uuid, p_worker_id uuid)
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select m.offered_wage
  from public.chat_threads t
  join public.messages m on m.thread_id = t.id
  where t.job_id = p_job_id and t.worker_id = p_worker_id
    and m.kind = 'wage_offer' and m.offer_status = 'accepted'
  order by m.created_at desc
  limit 1;
$$;

revoke execute on function private.negotiated_wage(uuid, uuid) from public, anon, authenticated;

-- BR-03: an edited job wage asks again only the workers on the posted wage.
-- Workers with their own deal keep it.
create or replace function private.jobs_after_wage_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.applications
  set needs_wage_reconfirm = true
  where job_id = new.id and status in ('submitted', 'accepted')
    and agreed_wage = old.wage_per_worker;
  return null;
end;
$$;

-- The employer accepts (only this worker's wage changes) or rejects.
create or replace function public.answer_wage_offer(p_message_id uuid, p_accept boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_message public.messages%rowtype;
  v_thread public.chat_threads%rowtype;
begin
  select * into v_message from public.messages where id = p_message_id for update;
  select * into v_thread from public.chat_threads where id = v_message.thread_id;
  if v_message.id is null or v_message.offer_status is distinct from 'pending'
     or v_thread.employer_id <> (select auth.uid()) then
    raise exception 'not_allowed' using errcode = 'P0001';
  end if;

  if p_accept then
    if not exists (select 1 from public.jobs j
                   where j.id = v_thread.job_id and j.status = 'open') then
      raise exception 'job_closed' using errcode = 'P0001';
    end if;
    -- The worker proposed this wage, so no need to ask them again. A worker
    -- who has not applied yet gets it when applying (negotiated_wage).
    update public.applications
    set agreed_wage = v_message.offered_wage, needs_wage_reconfirm = false
    where job_id = v_thread.job_id and worker_id = v_thread.worker_id
      and status in ('submitted', 'accepted');
    perform private.refresh_job_slots(v_thread.job_id);
  end if;

  update public.messages
  set offer_status = case when p_accept then 'accepted' else 'rejected' end
  where id = p_message_id;
end;
$$;

-- BR-03: agreeing to an edited wage takes the posted wage.
create or replace function public.confirm_wage(p_application_id uuid, p_agree boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app public.applications%rowtype;
begin
  select * into v_app from public.applications where id = p_application_id for update;
  if not found or v_app.worker_id <> (select auth.uid()) or not v_app.needs_wage_reconfirm then
    raise exception 'not_allowed' using errcode = 'P0001';
  end if;

  update public.applications
  set needs_wage_reconfirm = false,
      agreed_wage = case when p_agree
        then (select j.wage_per_worker from public.jobs j where j.id = v_app.job_id)
        else agreed_wage end,
      status = case when p_agree then status else 'withdrawn' end
  where id = v_app.id;

  perform private.refresh_job_slots(v_app.job_id);
end;
$$;

-- apply_to_job: the wage is this worker's chat deal, else the posted wage.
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
  values (p_job_id, v_user, p_cv,
          coalesce(private.negotiated_wage(p_job_id, v_user), v_job.wage_per_worker))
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

-- respond_invitation: same wage rule as apply_to_job.
create or replace function public.respond_invitation(
  p_invitation_id uuid,
  p_accept boolean,
  p_cv jsonb default '{}'::jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_inv public.invitations%rowtype;
  v_job public.jobs%rowtype;
  v_taken integer;
begin
  select * into v_inv from public.invitations where id = p_invitation_id for update;
  if not found or v_inv.worker_id <> v_user then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  if v_inv.status not in ('sent', 'seen') then
    raise exception 'not_allowed' using errcode = 'P0001';
  end if;

  if not p_accept then
    update public.invitations set status = 'rejected' where id = v_inv.id;
    return;
  end if;

  if not private.is_active_verified(v_user) then
    raise exception 'not_verified' using errcode = 'P0001';
  end if;
  if exists (
    select 1 from public.apply_restrictions r
    where r.user_id = v_user and r.restricted_until > now()
  ) then
    raise exception 'apply_restricted' using errcode = 'P0001';
  end if;
  if jsonb_typeof(coalesce(p_cv, '{}'::jsonb)) <> 'object' or pg_column_size(p_cv) > 20000 then
    raise exception 'invalid_cv' using errcode = 'P0001';
  end if;

  select * into v_job from public.jobs where id = v_inv.job_id for update;
  if v_job.status <> 'open' or v_job.moderation_status <> 'approved' or v_job.start_at <= now() then
    raise exception 'job_closed' using errcode = 'P0001';
  end if;
  select count(*) into v_taken from public.applications
  where job_id = v_job.id and status = 'accepted';
  if v_taken >= v_job.workers_needed then
    raise exception 'slots_full' using errcode = 'P0001';
  end if;

  insert into public.applications (job_id, worker_id, cv_snapshot, agreed_wage, status)
  values (v_job.id, v_user, coalesce(p_cv, '{}'::jsonb),
          coalesce(private.negotiated_wage(v_job.id, v_user), v_job.wage_per_worker),
          'accepted')
  on conflict (job_id, worker_id) do update
    set cv_snapshot = excluded.cv_snapshot,
        agreed_wage = excluded.agreed_wage,
        status = 'accepted',
        needs_wage_reconfirm = false
    where public.applications.status in ('withdrawn', 'submitted');

  update public.invitations set status = 'accepted' where id = v_inv.id;
  perform private.refresh_job_slots(v_job.id);
end;
$$;
