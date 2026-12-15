-- Milestone 6: job feed and search with rule-based matching (F-AI-04, PRD 7.9).
--
-- Documented weights, so the ranking can be audited:
--   skill appears in the job or its category ........ 40
--   past experience appears in the job .............. 15
--   distance, 25 at 0 km falling to 0 at the radius . 0..25
--   preferred job type .............................. 10
--   wage at or above the median of open jobs in the
--   same category ................................... 10
--   green job for a worker with green interest ...... 15
-- Never used: gender, religion, ethnicity, photo, marital status, age.

-- Everyday words per category, so "ngecat" finds a painting job.
create table public.category_keywords (
  category_slug text not null references public.job_categories (slug),
  keyword text not null check (keyword = lower(keyword)),
  primary key (category_slug, keyword)
);
alter table public.category_keywords enable row level security;
revoke all on public.category_keywords from anon, authenticated;
grant select on public.category_keywords to authenticated;
create policy category_keywords_select on public.category_keywords
  for select to authenticated using (true);

insert into public.category_keywords (category_slug, keyword)
select slug, unnest(words)
from (values
  ('household_cleaning', array['bersih', 'sapu', 'pel', 'setrika', 'art', 'rumah tangga']),
  ('cooking', array['masak', 'dapur', 'cuci piring', 'katering', 'kue']),
  ('childcare', array['anak', 'asuh', 'bayi', 'pengasuh']),
  ('elderly_care', array['lansia', 'orang tua', 'rawat']),
  ('laundry', array['laundry', 'cuci', 'setrika']),
  ('shop_assistant', array['toko', 'warung', 'kasir', 'jaga', 'jual']),
  ('event_helper', array['acara', 'pesta', 'pelayan', 'panitia']),
  ('moving_labor', array['angkat', 'angkut', 'pindah', 'kuli']),
  ('construction_painting', array['cat', 'ngecat', 'tukang', 'atap', 'bangunan', 'semen', 'listrik', 'las']),
  ('waste_management', array['sampah', 'pilah', 'daur ulang']),
  ('repair_service', array['servis', 'reparasi', 'perbaik', 'benerin', 'jahit', 'elektronik']),
  ('composting', array['kompos', 'organik']),
  ('greening', array['taman', 'tanam', 'pohon', 'tanaman']),
  ('urban_farming', array['kebun', 'hidroponik', 'sayur']),
  ('environment_cleanup', array['sungai', 'selokan', 'pantai', 'saluran'])
) as t(slug, words);

-- True when any word of p_needle (3+ letters) appears in p_haystack.
create or replace function private.shares_word(p_needle text, p_haystack text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select exists (
    select 1
    from regexp_split_to_table(lower(coalesce(p_needle, '')), '[^a-z]+') w
    where length(w) >= 3 and strpos(lower(coalesce(p_haystack, '')), w) > 0
  );
$$;

-- The feed ("Untukmu") and search. With p_job_id, that one job (for the
-- detail screen) without the feed filters. Returns only a rounded distance,
-- never the job or home point.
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
  matched_experience boolean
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
      + case when s.km is null then 0
          else greatest(0, round(25 * (1 - s.km / s.radius)))::int end
      + case when s.preferred then 10 else 0 end
      + case when s.good_wage then 10 else 0 end
      + case when s.green_match then 15 else 0 end),
    s.skill, s.experienced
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
