-- Home feed ranks by profile first (owner feedback 2026-12-14: "rekomendasi
-- kurang sesuai"). Before, distance + job type + wage (45) could beat a skill
-- match (40), so a near job that fits nothing came first. Now:
--   matching skills ......... 50 for the first, +10 each up to 3
--   matching experience ..... 20
--   done this category on UpahGo before .. 10
--   Hijau and I want Hijau .. 10
--   distance ................ 0..15 (online 7)
--   preferred job type ...... 5,  wage at or above the median .. 5
-- matched_skill now lists up to three matching skills for the reason line.
-- Same signature and columns, so the app is unchanged. Never uses gender,
-- religion, ethnicity, photo, marital status or age.

-- A skill or work title matches a job on what the work is, not where it
-- happens: place words ("rumah", "warung", "toko", ...) are dropped first, so
-- "Bersih-bersih rumah" no longer matches "bisa dikerjakan dari rumah".
-- When nothing is left (a skill that is only a place word), the plain
-- shares_word rule applies.
create or replace function private.skill_matches(p_skill text, p_haystack text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  with core as (
    select string_agg(w, ' ') as words
    from regexp_split_to_table(lower(coalesce(p_skill, '')), '[^a-z]+') w
    where length(w) >= 3 and w <> all (array[
      'rumah', 'warung', 'toko', 'kantor', 'kampus', 'sekolah', 'pasar',
      'gudang', 'kios', 'kedai', 'restoran', 'hotel', 'kos', 'kost',
      'acara', 'harian', 'lepas', 'online', 'offline', 'lokasi', 'tempat'
    ])
  )
  select case
    when coalesce(core.words, '') = '' then private.shares_word(p_skill, p_haystack)
    else private.shares_word(core.words, p_haystack)
  end
  from core;
$$;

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
      (select string_agg(m.name, ', ' order by m.name)
        from (select s.name from public.skills s
          where s.user_id = me.id and private.skill_matches(s.name, v.haystack)
          order by s.name limit 3) m) as skill,
      (select count(*)::int from public.skills s
        where s.user_id = me.id and private.skill_matches(s.name, v.haystack)) as skill_count,
      exists (select 1 from public.experiences e
        join public.jobs pj on pj.id = e.job_id
        where e.user_id = me.id and pj.category_slug = v.category_slug) as same_category_done,
      exists (select 1 from public.experiences e
        where e.user_id = me.id and private.skill_matches(e.title, v.haystack)) as experienced,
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
    -- Profile first: a job that fits my skills or work history always
    -- ranks above one that is only near or pays well. Non-profile points
    -- (distance 15 + type 5 + wage 5) add up to 25, under one skill (50).
    (case when s.skill_count > 0 then 50 + least(s.skill_count - 1, 2) * 10 else 0 end
      + case when s.experienced then 20 else 0 end
      + case when s.same_category_done then 10 else 0 end
      + case when s.green_match then 10 else 0 end
      -- Online work has no distance: a neutral half of the 15 points.
      + case when s.work_mode = 'online' then 7
          when s.km is null then 0
          else greatest(0, round(15 * (1 - least(s.km, s.radius) / s.radius)))::int end
      + case when s.preferred then 5 else 0 end
      + case when s.good_wage then 5 else 0 end),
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

