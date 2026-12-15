-- Edit a job, "Pekerjaan Selesai", reviews, reports, KTP retention.
-- PRD 7.2, 7.5, 7.6, 7.7, Bab 10 (Retensi data); BR-03, BR-09, BR-14.

create extension if not exists pg_cron;

-- ---------------------------------------------------------------------------
-- 1. Edit a job (PRD 7.2, BR-03). Only while open. Content is moderated again
--    with the same rules as publish_job. A wage change flags applicants for
--    re-confirmation through the existing jobs_after_wage_change trigger.
-- ---------------------------------------------------------------------------

-- The poster's own open job, in the shape the edit form needs.
create or replace function public.job_for_edit(p_job_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'title', j.title,
    'category_slug', j.category_slug,
    'description', j.description,
    'district_name', j.district_name,
    'address', l.address,
    'latitude', extensions.st_y(l.point::extensions.geometry),
    'longitude', extensions.st_x(l.point::extensions.geometry),
    'workers_needed', j.workers_needed,
    'responsibilities', to_jsonb(j.responsibilities),
    'qualifications', to_jsonb(j.qualifications),
    'job_type', j.job_type,
    'start_at', j.start_at,
    'end_at', j.end_at,
    'wage_per_worker', j.wage_per_worker
  )
  from public.jobs j
  left join public.job_locations l on l.job_id = j.id
  where j.id = p_job_id
    and j.poster_id = (select auth.uid())
    and j.status = 'open';
$$;

revoke execute on function public.job_for_edit(uuid) from public, anon;
grant execute on function public.job_for_edit(uuid) to authenticated;

-- Returns {"result": "published"|"held"|"rejected", "reason"?, "job_id"}.
create or replace function public.update_job(
  p_job_id uuid,
  p_title text,
  p_category_slug text,
  p_description text,
  p_district_name text,
  p_address text,
  p_latitude double precision,
  p_longitude double precision,
  p_workers_needed integer,
  p_responsibilities text[],
  p_qualifications text[],
  p_job_type text,
  p_start_at timestamptz,
  p_end_at timestamptz,
  p_working_hours text,
  p_wage_per_worker bigint
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_job public.jobs%rowtype;
  v_accepted integer;
  v_action text;
  v_reason text;
begin
  if v_user is null or not private.is_active_verified(v_user) then
    raise exception 'not_verified' using errcode = 'P0001';
  end if;

  select * into v_job from public.jobs where id = p_job_id for update;
  if not found or v_job.poster_id <> v_user then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  -- PRD 7.2: editable until the job waits for payment.
  if v_job.status <> 'open' then
    raise exception 'not_editable' using errcode = 'P0001';
  end if;

  if coalesce(cardinality(p_responsibilities), 0) = 0
     or p_latitude is null or p_longitude is null
     or coalesce(trim(p_address), '') = '' then
    raise exception 'missing_fields' using errcode = 'P0001';
  end if;
  if p_start_at <= now() then
    raise exception 'start_in_past' using errcode = 'P0001';
  end if;
  if cardinality(p_responsibilities) > 20 or coalesce(cardinality(p_qualifications), 0) > 20 then
    raise exception 'too_many_items' using errcode = 'P0001';
  end if;

  select count(*) into v_accepted from public.applications
  where job_id = p_job_id and status = 'accepted';
  if p_workers_needed < v_accepted then
    raise exception 'workers_below_accepted' using errcode = 'P0001';
  end if;

  select m.action, m.reason into v_action, v_reason
  from private.moderate_text(concat_ws(' ', p_title, p_description, p_address,
    array_to_string(p_responsibilities, ' '), array_to_string(p_qualifications, ' '))) m;

  -- BR-13: the edit is refused and the job stays as it was.
  if v_action = 'reject' then
    return jsonb_build_object('result', 'rejected', 'reason', v_reason, 'job_id', p_job_id);
  end if;

  update public.jobs
  set title = trim(p_title),
      category_slug = p_category_slug,
      description = coalesce(trim(p_description), ''),
      district_name = trim(p_district_name),
      workers_needed = p_workers_needed,
      responsibilities = p_responsibilities,
      qualifications = coalesce(p_qualifications, '{}'),
      job_type = p_job_type,
      start_at = p_start_at,
      end_at = p_end_at,
      working_hours = p_working_hours,
      wage_per_worker = p_wage_per_worker
  where id = p_job_id;

  -- Separate statement: jobs_before_write only resets moderation when the
  -- content changes, so this result sticks. A job hidden by reports stays
  -- hidden until an admin looks.
  update public.jobs
  set moderation_status = case
        when v_job.moderation_status = 'pending_review' and v_job.moderation_note = 'reported'
          then 'pending_review'
        when v_action = 'review' then 'pending_review'
        else 'approved' end,
      moderation_note = case
        when v_job.moderation_status = 'pending_review' and v_job.moderation_note = 'reported'
          then 'reported'
        else v_reason end
  where id = p_job_id;

  update public.job_locations
  set point = extensions.st_point(p_longitude, p_latitude)::extensions.geography,
      address = trim(p_address)
  where job_id = p_job_id;

  -- Fewer or more slots, or wage re-confirmations, change readiness (BR-04).
  perform private.refresh_job_slots(p_job_id);

  select moderation_status into v_job.moderation_status from public.jobs where id = p_job_id;
  return jsonb_build_object(
    'result', case when v_job.moderation_status = 'pending_review' then 'held' else 'published' end,
    'reason', v_reason,
    'job_id', p_job_id
  );
end;
$$;

revoke execute on function public.update_job(uuid, text, text, text, text, text, double precision,
  double precision, integer, text[], text[], text, timestamptz, timestamptz, text, bigint)
  from public, anon;
grant execute on function public.update_job(uuid, text, text, text, text, text, double precision,
  double precision, integer, text[], text[], text, timestamptz, timestamptz, text, bigint)
  to authenticated;

-- ---------------------------------------------------------------------------
-- 2. "Pekerjaan Selesai" (PRD 7.5, BR-09). Only the poster, per worker or
--    every worker at once. The wage moves through private.release_wage.
-- ---------------------------------------------------------------------------

-- Accepted workers of the caller's job, with work status and whether the
-- caller already reviewed them.
create or replace function public.job_crew(p_job_id uuid)
returns table (
  application_id uuid,
  worker_id uuid,
  full_name text,
  work_status text,
  reviewed boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  select a.id, a.worker_id, p.full_name, a.work_status,
    exists (
      select 1 from public.reviews r
      where r.job_id = a.job_id and r.reviewer_id = (select auth.uid())
        and r.reviewee_id = a.worker_id
    )
  from public.applications a
  join public.jobs j on j.id = a.job_id
  join public.profiles p on p.id = a.worker_id
  where a.job_id = p_job_id
    and a.status = 'accepted'
    and j.poster_id = (select auth.uid())
  order by p.full_name;
$$;

revoke execute on function public.job_crew(uuid) from public, anon;
grant execute on function public.job_crew(uuid) to authenticated;

-- p_application_id null = every worker still working. Returns how many
-- wages were released.
create or replace function public.complete_work(p_job_id uuid, p_application_id uuid default null)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job public.jobs%rowtype;
  v_app_id uuid;
  v_count integer := 0;
begin
  select * into v_job from public.jobs where id = p_job_id;
  if not found or v_job.poster_id <> (select auth.uid()) then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  if v_job.status <> 'in_progress' then
    raise exception 'not_in_progress' using errcode = 'P0001';
  end if;

  for v_app_id in
    select a.id from public.applications a
    where a.job_id = p_job_id
      and a.status = 'accepted'
      and a.work_status in ('working', 'completed')
      and (p_application_id is null or a.id = p_application_id)
  loop
    if private.release_wage(v_app_id, 'employer_confirmed') = 'released' then
      v_count := v_count + 1;
    end if;
  end loop;

  if p_application_id is not null and v_count = 0 then
    raise exception 'not_releasable' using errcode = 'P0001';
  end if;
  return v_count;
end;
$$;

revoke execute on function public.complete_work(uuid, uuid) from public, anon;
grant execute on function public.complete_work(uuid, uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 3. Reviews (PRD 7.6, BR-14). Only between the poster and a worker whose
--    wage was released. Hidden until both reviewed or 7 days passed; the
--    profile rating counts visible reviews only.
-- ---------------------------------------------------------------------------

-- Recounts rating_avg / rating_count for people with newly visible reviews.
alter table public.reviews add column rating_counted boolean not null default false;

create or replace function private.publish_due_reviews()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_people uuid[];
begin
  with due as (
    update public.reviews
    set rating_counted = true
    where not rating_counted and visible_at <= now()
    returning reviewee_id
  )
  select array_agg(distinct reviewee_id) into v_people from due;

  if v_people is null then
    return;
  end if;

  update public.profiles p
  set rating_avg = s.avg_rating,
      rating_count = s.review_count
  from (
    select r.reviewee_id, round(avg(r.rating), 2) as avg_rating, count(*)::integer as review_count
    from public.reviews r
    where r.reviewee_id = any (v_people) and r.visible_at <= now()
    group by r.reviewee_id
  ) s
  where p.id = s.reviewee_id;
end;
$$;

revoke execute on function private.publish_due_reviews() from public, anon, authenticated;

create or replace function public.submit_review(
  p_job_id uuid,
  p_reviewee_id uuid,
  p_rating integer,
  p_comment text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_poster uuid;
  v_role text;
  v_id uuid;
begin
  if p_rating is null or p_rating not between 1 and 5 then
    raise exception 'invalid_rating' using errcode = 'P0001';
  end if;

  select poster_id into v_poster from public.jobs where id = p_job_id;

  if v_user = v_poster and exists (
    select 1 from public.applications a
    where a.job_id = p_job_id and a.worker_id = p_reviewee_id
      and a.status = 'accepted' and a.work_status = 'released'
  ) then
    v_role := 'employer';
  elsif p_reviewee_id = v_poster and exists (
    select 1 from public.applications a
    where a.job_id = p_job_id and a.worker_id = v_user
      and a.status = 'accepted' and a.work_status = 'released'
  ) then
    v_role := 'worker';
  else
    raise exception 'not_allowed' using errcode = 'P0001';
  end if;

  insert into public.reviews (job_id, reviewer_id, reviewee_id, reviewer_role, rating, comment)
  values (p_job_id, v_user, p_reviewee_id, v_role, p_rating, nullif(trim(p_comment), ''))
  on conflict on constraint reviews_once do nothing
  returning id into v_id;

  if v_id is null then
    raise exception 'already_reviewed' using errcode = 'P0001';
  end if;

  -- Both sides reviewed: show both now.
  update public.reviews
  set visible_at = now()
  where job_id = p_job_id
    and visible_at > now()
    and exists (
      select 1 from public.reviews other
      where other.job_id = p_job_id
        and other.reviewer_id = p_reviewee_id and other.reviewee_id = v_user
    )
    and ((reviewer_id = v_user and reviewee_id = p_reviewee_id)
      or (reviewer_id = p_reviewee_id and reviewee_id = v_user));

  perform private.publish_due_reviews();
end;
$$;

revoke execute on function public.submit_review(uuid, uuid, integer, text) from public, anon;
grant execute on function public.submit_review(uuid, uuid, integer, text) to authenticated;

-- Reviews that become visible after 7 days are counted every hour.
select cron.schedule(
  'publish-due-reviews',
  '0 * * * *',
  $$select private.publish_due_reviews()$$
);

-- ---------------------------------------------------------------------------
-- 4. Reports (PRD 7.7). Filing uses the existing insert grant on reports.
--    A job reported by 3 different verified accounts within 24 hours is
--    hidden until an admin reviews it.
-- ---------------------------------------------------------------------------
create or replace function private.reports_after_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.target_type = 'job' and (
    select count(distinct r.reporter_id)
    from public.reports r
    join public.profiles p on p.id = r.reporter_id and p.verification_status = 'verified'
    where r.target_type = 'job'
      and r.target_id = new.target_id
      and r.created_at > now() - interval '24 hours'
  ) >= 3 then
    update public.jobs
    set moderation_status = 'pending_review', moderation_note = 'reported'
    where id = new.target_id and moderation_status = 'approved';
  end if;
  return null;
end;
$$;

create trigger reports_after_insert
  after insert on public.reports
  for each row execute function private.reports_after_insert();

-- Evidence photos, private. Files live under "<user_id>/..."; only the
-- service role and admins read them.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('report-evidence', 'report-evidence', false, 5242880, array['image/jpeg', 'image/png'])
on conflict (id) do nothing;

create policy report_evidence_insert_own_folder on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'report-evidence'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- ---------------------------------------------------------------------------
-- 5. KTP retention (Bab 10). Once a verification is final, the purge-ktp
--    Edge Function deletes the KTP photo and selfie through the Storage API,
--    then marks the row. Service role only.
-- ---------------------------------------------------------------------------
create or replace function public.ktp_files_to_purge()
returns table (user_id uuid, ktp_image_path text, selfie_image_path text)
language sql
stable
security definer
set search_path = ''
as $$
  select iv.user_id, iv.ktp_image_path, iv.selfie_image_path
  from private.identity_verifications iv
  where iv.status in ('verified', 'rejected')
    and iv.ktp_deleted_at is null
    and (iv.ktp_image_path is not null or iv.selfie_image_path is not null)
  limit 100;
$$;

create or replace function public.mark_ktp_purged(p_user_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update private.identity_verifications
  set ktp_image_path = null, selfie_image_path = null, ktp_deleted_at = now()
  where user_id = p_user_id and status in ('verified', 'rejected');
$$;

revoke execute on function public.ktp_files_to_purge() from public, anon, authenticated;
revoke execute on function public.mark_ktp_purged(uuid) from public, anon, authenticated;
grant execute on function public.ktp_files_to_purge() to service_role;
grant execute on function public.mark_ktp_purged(uuid) to service_role;
