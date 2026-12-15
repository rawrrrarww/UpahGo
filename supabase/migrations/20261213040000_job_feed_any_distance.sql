-- Home "Jarak" filter can be switched off: p_any_distance keeps jobs beyond
-- the saved radius (still sorted nearest first, and scored as before). The
-- saved max_distance_km is untouched; it still drives worker matching.

drop function public.job_feed(text, text, boolean, text, uuid, integer);

create or replace function public.job_feed(
  p_query text default null,
  p_category_slug text default null,
  p_green_only boolean default false,
  p_job_type text default null,
  p_job_id uuid default null,
  p_limit integer default 50,
  p_any_distance boolean default false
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
  photo_paths text[]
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
    s.skill, s.experienced, s.work_mode, s.photo_paths
  from scored s
  join public.profiles p on p.id = s.poster_id and p.account_status = 'active'
  where p_job_id is not null or (
    s.free_slots > 0
    -- Jobs without a known distance are kept, never silently hidden.
    and (coalesce(p_any_distance, false) or s.km is null or s.km <= s.radius)
    and (p_category_slug is null or s.category_slug = p_category_slug)
    and (not coalesce(p_green_only, false) or s.is_green)
    and (p_job_type is null or s.job_type = p_job_type)
    and (coalesce(trim(p_query), '') = ''
      or strpos(lower(s.haystack || ' ' || s.district_name), lower(trim(p_query))) > 0)
  )
  order by 21 desc, s.km asc nulls last, s.start_at
  limit least(greatest(coalesce(p_limit, 50), 1), 100);
$$;

revoke execute on function public.job_feed(text, text, boolean, text, uuid, integer, boolean) from public, anon;
grant execute on function public.job_feed(text, text, boolean, text, uuid, integer, boolean) to authenticated;
