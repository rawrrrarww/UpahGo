-- Work mode (onsite / online / hybrid) and an optional job photo.
--
-- Online jobs have no workplace: they need only a district, store no
-- job_locations row, reach workers at any distance, and score a neutral 12
-- of the 25 distance points. Auto-invite (match_workers) stays distance
-- based, so online jobs send none.

alter table public.jobs
  add column work_mode text not null default 'onsite'
    check (work_mode in ('onsite', 'online', 'hybrid')),
  add column photo_path text
    check (photo_path is null or char_length(photo_path) <= 200);

-- Listing photos are public: every signed-in user sees the feed. Files live
-- under "<user_id>/<uuid>.jpg"; only the owner writes or deletes them.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('job-photos', 'job-photos', true, 3145728, array['image/jpeg', 'image/png'])
on conflict (id) do nothing;

create policy job_photos_insert_own_folder on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'job-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy job_photos_delete_own_folder on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'job-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- ---------------------------------------------------------------------------
-- publish_job and update_job gain two trailing parameters with defaults, so
-- the old 15/16-argument calls keep working.
-- ---------------------------------------------------------------------------
drop function public.publish_job(text, text, text, text, text, double precision,
  double precision, integer, text[], text[], text, timestamptz, timestamptz, text, bigint);

create or replace function public.publish_job(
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
  p_wage_per_worker bigint,
  p_work_mode text default 'onsite',
  p_photo_path text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_action text;
  v_reason text;
  v_job_id uuid;
begin
  if v_user is null or not private.is_active_verified(v_user) then
    raise exception 'not_verified' using errcode = 'P0001';
  end if;
  if private.is_posting_restricted(v_user) then
    raise exception 'posting_restricted' using errcode = 'P0001';
  end if;
  if coalesce(cardinality(p_responsibilities), 0) = 0
     or coalesce(trim(p_district_name), '') = ''
     or (p_work_mode <> 'online' and (p_latitude is null or p_longitude is null
       or coalesce(trim(p_address), '') = '')) then
    raise exception 'missing_fields' using errcode = 'P0001';
  end if;
  if p_work_mode not in ('onsite', 'online', 'hybrid') then
    raise exception 'bad_work_mode' using errcode = 'P0001';
  end if;
  -- Only a file in the poster's own folder of the job-photos bucket.
  if p_photo_path is not null
     and p_photo_path !~ ('^' || v_user::text || '/[0-9a-f-]{36}\.(jpg|png)$') then
    raise exception 'bad_photo' using errcode = 'P0001';
  end if;
  if p_start_at <= now() then
    raise exception 'start_in_past' using errcode = 'P0001';
  end if;
  if cardinality(p_responsibilities) > 20 or coalesce(cardinality(p_qualifications), 0) > 20 then
    raise exception 'too_many_items' using errcode = 'P0001';
  end if;

  select m.action, m.reason into v_action, v_reason
  from private.moderate_text(concat_ws(' ', p_title, p_description, p_address,
    array_to_string(p_responsibilities, ' '), array_to_string(p_qualifications, ' '))) m;

  -- BR-13: asking applicants for money is refused outright.
  if v_action = 'reject' then
    return jsonb_build_object('result', 'rejected', 'reason', v_reason);
  end if;

  insert into public.jobs (
    poster_id, title, category_slug, description, district_name, workers_needed,
    responsibilities, qualifications, job_type, start_at, end_at, working_hours,
    wage_per_worker, status, moderation_status, moderation_note, work_mode, photo_path
  )
  values (
    v_user, trim(p_title), p_category_slug, coalesce(trim(p_description), ''),
    trim(p_district_name), p_workers_needed, p_responsibilities,
    coalesce(p_qualifications, '{}'), p_job_type, p_start_at, p_end_at,
    p_working_hours, p_wage_per_worker, 'open',
    case when v_action = 'review' then 'pending_review' else 'approved' end,
    v_reason, p_work_mode, p_photo_path
  )
  returning id into v_job_id;

  -- An online job has no workplace to point at.
  if p_work_mode <> 'online' then
    insert into public.job_locations (job_id, point, address)
    values (v_job_id,
      extensions.st_point(p_longitude, p_latitude)::extensions.geography,
      trim(p_address));
  end if;

  return jsonb_build_object(
    'result', case when v_action = 'review' then 'held' else 'published' end,
    'reason', v_reason,
    'job_id', v_job_id
  );
end;
$$;

revoke execute on function public.publish_job(text, text, text, text, text, double precision,
  double precision, integer, text[], text[], text, timestamptz, timestamptz, text, bigint, text, text) from public, anon;
grant execute on function public.publish_job(text, text, text, text, text, double precision,
  double precision, integer, text[], text[], text, timestamptz, timestamptz, text, bigint, text, text) to authenticated;

drop function public.update_job(uuid, text, text, text, text, text, double precision,
  double precision, integer, text[], text[], text, timestamptz, timestamptz, text, bigint);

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
  p_wage_per_worker bigint,
  p_work_mode text default 'onsite',
  p_photo_path text default null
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
     or coalesce(trim(p_district_name), '') = ''
     or (p_work_mode <> 'online' and (p_latitude is null or p_longitude is null
       or coalesce(trim(p_address), '') = '')) then
    raise exception 'missing_fields' using errcode = 'P0001';
  end if;
  if p_work_mode not in ('onsite', 'online', 'hybrid') then
    raise exception 'bad_work_mode' using errcode = 'P0001';
  end if;
  -- Only a file in the poster's own folder of the job-photos bucket.
  if p_photo_path is not null
     and p_photo_path !~ ('^' || v_user::text || '/[0-9a-f-]{36}\.(jpg|png)$') then
    raise exception 'bad_photo' using errcode = 'P0001';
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
      wage_per_worker = p_wage_per_worker,
      work_mode = p_work_mode,
      photo_path = p_photo_path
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

  if p_work_mode = 'online' then
    delete from public.job_locations where job_id = p_job_id;
  else
    insert into public.job_locations (job_id, point, address)
    values (p_job_id, extensions.st_point(p_longitude, p_latitude)::extensions.geography,
      trim(p_address))
    on conflict (job_id) do update
    set point = excluded.point, address = excluded.address;
  end if;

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
  double precision, integer, text[], text[], text, timestamptz, timestamptz, text, bigint, text, text)
  from public, anon;
grant execute on function public.update_job(uuid, text, text, text, text, text, double precision,
  double precision, integer, text[], text[], text, timestamptz, timestamptz, text, bigint, text, text)
  to authenticated;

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
    'wage_per_worker', j.wage_per_worker,
    'work_mode', j.work_mode,
    'photo_path', j.photo_path
  )
  from public.jobs j
  left join public.job_locations l on l.job_id = j.id
  where j.id = p_job_id
    and j.poster_id = (select auth.uid())
    and j.status = 'open';
$$;

-- ---------------------------------------------------------------------------
-- job_feed returns work_mode and photo_path as new trailing columns.
-- ---------------------------------------------------------------------------
drop function public.job_feed(text, text, boolean, text, uuid, integer);

create or replace function public.job_feed(
  p_query text default null,
  p_category_slug text default null,
  p_green_only boolean default false,
  p_job_type text default null,
  p_job_id uuid default null,
  p_limit integer default 50
)
returns table (
  id uuid,
  poster_id uuid,
  poster_name text,
  poster_rating numeric,
  title text,
  category_slug text,
  is_green boolean,
  description text,
  responsibilities text[],
  qualifications text[],
  job_type text,
  district_name text,
  distance_km numeric,
  start_at timestamptz,
  end_at timestamptz,
  working_hours text,
  wage_per_worker bigint,
  workers_needed integer,
  slots_left integer,
  status text,
  score integer,
  matched_skill text,
  matched_experience boolean,
  work_mode text,
  photo_path text
)
language sql
stable
security definer
set search_path = ''
as $$
  with me as (
    select p.id, p.max_distance_km, p.preferred_job_types, p.green_interest, l.home_point
    from public.profiles p
    left join public.profile_locations l on l.user_id = p.id
    where p.id = (select auth.uid())
  ),
  visible as (
    select j.*,
      concat_ws(' ', j.title, j.description, array_to_string(j.responsibilities, ' '),
        array_to_string(j.qualifications, ' '),
        (select string_agg(k.keyword, ' ') from public.category_keywords k
          where k.category_slug = j.category_slug)) as haystack,
      j.workers_needed - (
        select count(*)::int from public.applications a
        where a.job_id = j.id and a.status = 'accepted') as free_slots
    from public.jobs j, me
    where case
      when p_job_id is not null then
        j.id = p_job_id and (
          (j.status = 'open' and j.moderation_status = 'approved')
          or j.poster_id = me.id
          or exists (select 1 from public.applications a where a.job_id = j.id and a.worker_id = me.id))
      else
        j.status = 'open' and j.moderation_status = 'approved'
        and j.poster_id <> me.id
        and j.start_at > now()
        and not exists (select 1 from public.job_dismissals d where d.job_id = j.id and d.user_id = me.id)
    end
  ),
  scored as (
    select v.*,
      case when l.point is null or me.home_point is null then null
        else (extensions.st_distance(l.point, me.home_point) / 1000.0)::numeric end as km,
      (select s.name from public.skills s
        where s.user_id = me.id and private.shares_word(s.name, v.haystack)
        order by s.name limit 1) as skill,
      exists (select 1 from public.experiences e
        where e.user_id = me.id and private.shares_word(e.title, v.haystack)) as experienced,
      v.job_type = any (me.preferred_job_types) as preferred,
      v.wage_per_worker >= coalesce((
        select percentile_cont(0.5) within group (order by o.wage_per_worker)
        from public.jobs o
        where o.category_slug = v.category_slug and o.status = 'open'
          and o.moderation_status = 'approved'), 0) as good_wage,
      v.is_green and me.green_interest as green_match,
      me.max_distance_km as radius
    from visible v
    cross join me
    left join public.job_locations l on l.job_id = v.id
  )
  select s.id, s.poster_id, p.full_name, p.rating_avg, s.title, s.category_slug, s.is_green,
    s.description, s.responsibilities, s.qualifications, s.job_type, s.district_name,
    round(s.km, 1), s.start_at, s.end_at, s.working_hours, s.wage_per_worker,
    s.workers_needed, greatest(s.free_slots, 0), s.status,
    (case when s.skill is not null then 40 else 0 end
      + case when s.experienced then 15 else 0 end
      -- Online work has no distance: a neutral half of the 25 points.
      + case when s.work_mode = 'online' then 12
          when s.km is null then 0
          else greatest(0, round(25 * (1 - s.km / s.radius)))::int end
      + case when s.preferred then 10 else 0 end
      + case when s.good_wage then 10 else 0 end
      + case when s.green_match then 15 else 0 end),
    s.skill, s.experienced, s.work_mode, s.photo_path
  from scored s
  join public.profiles p on p.id = s.poster_id and p.account_status = 'active'
  where p_job_id is not null or (
    s.free_slots > 0
    -- Jobs without a known distance are kept, never silently hidden.
    and (s.km is null or s.km <= s.radius)
    and (p_category_slug is null or s.category_slug = p_category_slug)
    and (not coalesce(p_green_only, false) or s.is_green)
    and (p_job_type is null or s.job_type = p_job_type)
    and (coalesce(trim(p_query), '') = ''
      or strpos(lower(s.haystack || ' ' || s.district_name), lower(trim(p_query))) > 0)
  )
  order by 21 desc, s.km asc nulls last, s.start_at
  limit least(greatest(coalesce(p_limit, 50), 1), 100);
$$;

revoke execute on function public.job_feed(text, text, boolean, text, uuid, integer) from public, anon;
grant execute on function public.job_feed(text, text, boolean, text, uuid, integer) to authenticated;
