-- F-AI-08 (auto find workers), F-AI-04 (very good match notice), F-AI-06
-- (fair wage), F-AI-02 data (portfolio photos, verified UpahGo work).
-- Matching is the rule-based engine in Postgres (team decision 2026-11-30),
-- with the same weights as rank_applicants (F-AI-05):
--   skills that match the job .......... 15 each, up to 45
--   matching experience ................ 20, plus 1 per 6 months up to 10
--   distance, 15 at 0 km to 0 at 20 km . 0..15
--   rating (average x 2) ............... 0..10
--   jobs completed on UpahGo ........... 1 each, up to 10
-- Never used: gender, religion, ethnicity, photo, marital status, age.

-- ===========================================================================
-- 1. Candidate search for one job (F-AI-05 engine over every worker)
-- ===========================================================================
create or replace function private.match_workers(p_job_id uuid)
returns table (worker_id uuid, score integer, km numeric)
language sql
stable
security definer
set search_path = ''
as $$
  with job as (
    select j.id, j.poster_id, j.job_type, l.point,
      concat_ws(' ', j.title, j.description, array_to_string(j.responsibilities, ' '),
        array_to_string(j.qualifications, ' '),
        (select string_agg(k.keyword, ' ') from public.category_keywords k
          where k.category_slug = j.category_slug)) as haystack
    from public.jobs j
    left join public.job_locations l on l.job_id = j.id
    where j.id = p_job_id
  ),
  worker as (
    select p.id, p.rating_avg, p.jobs_completed as done, p.max_distance_km,
      (select count(*) from public.skills s
        where s.user_id = p.id and private.shares_word(s.name, job.haystack))::int as skills,
      coalesce((select sum(coalesce(e.duration_months, 0))::int from public.experiences e
        where e.user_id = p.id and private.shares_word(e.title, job.haystack)), 0) as months,
      exists (select 1 from public.experiences e
        where e.user_id = p.id and private.shares_word(e.title, job.haystack)) as experienced,
      (extensions.st_distance(h.home_point, job.point) / 1000.0)::numeric as km
    from job
    join public.profiles p on p.id <> job.poster_id
      and p.verification_status = 'verified'
      and p.account_status = 'active'
      and job.job_type = any (p.preferred_job_types)
    join public.profile_locations h on h.user_id = p.id
    where job.point is not null
      and not exists (
        select 1 from public.apply_restrictions r
        where r.user_id = p.id and r.restricted_until > now()
      )
  )
  select w.id,
    (least(w.skills * 15, 45)
      + case when w.experienced then 20 + least(w.months / 6, 10) else 0 end
      + greatest(0, round(15 * (1 - w.km / 20)))::int
      + coalesce(round(w.rating_avg * 2)::int, 0)
      + least(w.done, 10)),
    round(w.km, 1)
  from worker w
  -- Within the worker's own radius, and with something relevant to offer.
  where w.km <= w.max_distance_km and (w.skills > 0 or w.experienced)
  order by 2 desc;
$$;

revoke execute on function private.match_workers(uuid) from public, anon, authenticated;

-- ===========================================================================
-- 2. F-AI-08: invitations in waves
-- ===========================================================================
alter table public.profiles add column accept_invitations boolean not null default true;
grant update (accept_invitations) on public.profiles to authenticated;

alter table public.notifications drop constraint notifications_kind_check;
alter table public.notifications
  add constraint notifications_kind_check check (kind in (
    'application_new', 'application_accepted', 'application_rejected',
    'chat_message', 'wage_offer', 'wage_offer_answered',
    'qris_ready', 'payment_paid', 'job_cancelled',
    'work_done', 'wage_released', 'wage_refunded',
    'review_received', 'report_resolved',
    'no_show_claimed', 'reminder_complete',
    'invitation', 'job_match'
  ));

-- PRD F-AI-08: 3x the missing workers per wave; at most 10 invitations per
-- worker per day; at most 5 waves per job.
create or replace function private.send_invitation_wave(p_job_id uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job public.jobs%rowtype;
  v_needed integer;
  v_wave integer;
  v_count integer;
begin
  select * into v_job from public.jobs where id = p_job_id for update;
  if v_job.status <> 'open' or v_job.moderation_status <> 'approved'
     or not v_job.auto_find_workers or v_job.start_at <= now() then
    return 0;
  end if;

  v_needed := v_job.workers_needed - (
    select count(*) from public.applications
    where job_id = p_job_id and status = 'accepted');
  select coalesce(max(wave), 0) + 1 into v_wave from public.invitations where job_id = p_job_id;
  if v_needed <= 0 or v_wave > 5 then
    return 0;
  end if;

  with picked as (
    select m.worker_id
    from private.match_workers(p_job_id) m
    join public.profiles p on p.id = m.worker_id and p.accept_invitations
    where not exists (
        select 1 from public.invitations i
        where i.job_id = p_job_id and i.worker_id = m.worker_id)
      and not exists (
        select 1 from public.applications a
        where a.job_id = p_job_id and a.worker_id = m.worker_id)
      and (select count(*) from public.invitations i
        where i.worker_id = m.worker_id and i.created_at > now() - interval '1 day') < 10
    order by m.score desc
    limit 3 * v_needed
  ),
  sent as (
    insert into public.invitations (job_id, worker_id, wave)
    select p_job_id, worker_id, v_wave from picked
    returning worker_id
  )
  select count(*) into v_count from (
    select private.notify(s.worker_id, 'invitation', p_job_id,
      jsonb_build_object('job_title', v_job.title, 'amount', v_job.wage_per_worker))
    from sent s
  ) n;

  return v_count;
end;
$$;

revoke execute on function private.send_invitation_wave(uuid) from public, anon, authenticated;

-- "Posting dan cari pekerja" / "Cari pekerja otomatis" (poster only).
-- A job still in moderation gets its first wave from the scheduler once
-- approved.
create or replace function public.start_auto_find(p_job_id uuid)
returns integer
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
  if v_job.status <> 'open' then
    raise exception 'job_closed' using errcode = 'P0001';
  end if;
  update public.jobs set auto_find_workers = true where id = p_job_id;
  return private.send_invitation_wave(p_job_id);
end;
$$;

-- Next wave when the slots are still not full 30 minutes after the last.
create or replace function private.next_invitation_waves()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job_id uuid;
begin
  for v_job_id in
    select j.id from public.jobs j
    where j.status = 'open' and j.moderation_status = 'approved'
      and j.auto_find_workers and j.start_at > now()
      and coalesce((select max(i.created_at) from public.invitations i where i.job_id = j.id),
        '-infinity'::timestamptz) < now() - interval '30 minutes'
  loop
    perform private.send_invitation_wave(v_job_id);
  end loop;
end;
$$;

revoke execute on function private.next_invitation_waves() from public, anon, authenticated;
select cron.schedule('invitation-waves', '*/10 * * * *',
  $$select private.next_invitation_waves()$$);

-- The worker answers. Only "Terima" puts them on the job (never without
-- their consent); the employer chose auto-find, so the slot fills at once.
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
  values (v_job.id, v_user, coalesce(p_cv, '{}'::jsonb), v_job.wage_per_worker, 'accepted')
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

create or replace function public.mark_invitations_seen()
returns void
language sql
security definer
set search_path = ''
as $$
  update public.invitations set status = 'seen'
  where worker_id = (select auth.uid()) and status = 'sent';
$$;

revoke execute on function public.start_auto_find(uuid), public.respond_invitation(uuid, boolean, jsonb),
  public.mark_invitations_seen() from public, anon;
grant execute on function public.start_auto_find(uuid), public.respond_invitation(uuid, boolean, jsonb),
  public.mark_invitations_seen() to authenticated;

-- ===========================================================================
-- 3. F-AI-04: tell workers about a very good match when a job goes live.
--    Score >= 50 of 120, top 20 workers, never twice for the same job.
-- ===========================================================================
create or replace function private.notify_job_matches()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'open' and new.moderation_status = 'approved'
     and (tg_op = 'INSERT' or old.moderation_status is distinct from 'approved'
       or old.status is distinct from 'open') then
    perform private.notify(m.worker_id, 'job_match', new.id,
      jsonb_build_object('job_title', new.title, 'amount', new.wage_per_worker))
    from (
      select mw.worker_id from private.match_workers(new.id) mw
      where mw.score >= 50
        and not exists (
          select 1 from public.notifications n
          where n.user_id = mw.worker_id and n.job_id = new.id and n.kind = 'job_match')
      order by mw.score desc
      limit 20
    ) m;
  end if;
  return null;
end;
$$;

-- The location row is inserted after the job, so match on the location.
create or replace function private.notify_job_matches_on_location()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job public.jobs%rowtype;
begin
  select * into v_job from public.jobs where id = new.job_id;
  if v_job.status = 'open' and v_job.moderation_status = 'approved' then
    perform private.notify(m.worker_id, 'job_match', v_job.id,
      jsonb_build_object('job_title', v_job.title, 'amount', v_job.wage_per_worker))
    from (
      select mw.worker_id from private.match_workers(v_job.id) mw
      where mw.score >= 50
        and not exists (
          select 1 from public.notifications n
          where n.user_id = mw.worker_id and n.job_id = v_job.id and n.kind = 'job_match')
      order by mw.score desc
      limit 20
    ) m;
  end if;
  return null;
end;
$$;

create trigger jobs_notify_matches
  after update of status, moderation_status on public.jobs
  for each row execute function private.notify_job_matches();
create trigger job_locations_notify_matches
  after insert on public.job_locations
  for each row execute function private.notify_job_matches_on_location();

-- ===========================================================================
-- 4. F-AI-06: fair wage per category + region (kecamatan), from wages agreed
--    on finished work only, as a daily rate. Outliers outside 1.5 x IQR are
--    dropped. Shown only from 30 samples.
-- ===========================================================================
create or replace function private.refresh_wage_stats()
returns void
language sql
security definer
set search_path = ''
as $$
  with samples as (
    select j.category_slug, lower(trim(j.district_name)) as region,
      (a.agreed_wage::numeric
        / greatest(1, ceil(extract(epoch from (j.end_at - j.start_at)) / 86400.0))) as daily
    from public.applications a
    join public.jobs j on j.id = a.job_id
    where a.work_status = 'released'
  ),
  quartiles as (
    select category_slug, region,
      percentile_cont(0.25) within group (order by daily) as q1,
      percentile_cont(0.75) within group (order by daily) as q3
    from samples group by category_slug, region
  ),
  clean as (
    select s.* from samples s
    join quartiles q using (category_slug, region)
    where s.daily between q.q1 - 1.5 * (q.q3 - q.q1) and q.q3 + 1.5 * (q.q3 - q.q1)
  )
  insert into public.wage_stats (category_slug, region, sample_size, median_wage, p25_wage, p75_wage, updated_at)
  select category_slug, region, count(*),
    greatest(1, round(percentile_cont(0.5) within group (order by daily)))::bigint,
    greatest(1, round(percentile_cont(0.25) within group (order by daily)))::bigint,
    greatest(1, round(percentile_cont(0.75) within group (order by daily)))::bigint,
    now()
  from clean
  group by category_slug, region
  on conflict (category_slug, region) do update
    set sample_size = excluded.sample_size,
        median_wage = excluded.median_wage,
        p25_wage = excluded.p25_wage,
        p75_wage = excluded.p75_wage,
        updated_at = excluded.updated_at;
$$;

revoke execute on function private.refresh_wage_stats() from public, anon, authenticated;
select cron.schedule('refresh-wage-stats', '30 2 * * *',
  $$select private.refresh_wage_stats()$$);

-- The range for a category + district, or null below the 30-sample bar.
create or replace function public.wage_range(p_category_slug text, p_district_name text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'sample_size', w.sample_size, 'median', w.median_wage,
    'p25', w.p25_wage, 'p75', w.p75_wage, 'updated_at', w.updated_at)
  from public.wage_stats w
  where w.category_slug = p_category_slug
    and w.region = lower(trim(p_district_name))
    and w.sample_size >= 30;
$$;

revoke execute on function public.wage_range(text, text) from public, anon;
grant execute on function public.wage_range(text, text) to authenticated;

-- ===========================================================================
-- 5. F-AI-02 data: finished UpahGo work becomes a verified portfolio entry,
--    and project photos live in a private bucket.
-- ===========================================================================
create or replace function private.add_verified_experience()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job public.jobs%rowtype;
begin
  select * into v_job from public.jobs where id = new.job_id;
  insert into public.experiences (
    user_id, title, description, duration_months, verified_by_upahgo, job_id
  )
  select new.worker_id, left(v_job.title, 120), left(v_job.description, 2000),
    greatest(0, (extract(epoch from (v_job.end_at - v_job.start_at)) / 2592000)::int),
    true, v_job.id
  where not exists (
    select 1 from public.experiences e
    where e.user_id = new.worker_id and e.job_id = v_job.id
  );
  return null;
end;
$$;

create trigger applications_verified_experience
  after update of work_status on public.applications
  for each row when (new.work_status = 'released' and old.work_status is distinct from 'released')
  execute function private.add_verified_experience();

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('portfolio', 'portfolio', false, 5242880, array['image/jpeg', 'image/png'])
on conflict (id) do nothing;

create policy portfolio_insert_own_folder on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'portfolio'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy portfolio_select_own_folder on storage.objects
  for select to authenticated
  using (
    bucket_id = 'portfolio'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy portfolio_delete_own_folder on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'portfolio'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
