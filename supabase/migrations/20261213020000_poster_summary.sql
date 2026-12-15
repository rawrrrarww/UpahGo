-- Poster row on the job detail screen: name, last active, district, rating,
-- and how many jobs they have posted.

alter table public.profiles add column last_active_at timestamptz;

-- The app calls this on open and on resume. Written at most every 5 minutes.
create or replace function public.touch_last_active()
returns void
language sql
security definer
set search_path = ''
as $$
  update public.profiles
  set last_active_at = now()
  where id = (select auth.uid())
    and (last_active_at is null or last_active_at < now() - interval '5 minutes');
$$;

revoke execute on function public.touch_last_active() from public, anon;
grant execute on function public.touch_last_active() to authenticated;

-- Public facts about a poster for signed-in users. No phone, no exact home.
create or replace function public.poster_summary(p_user_id uuid)
returns table (
  full_name text,
  district_name text,
  rating_avg numeric,
  rating_count integer,
  jobs_posted integer,
  last_active_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select p.full_name, p.district_name, p.rating_avg, p.rating_count,
    (select count(*)::int from public.jobs j
      where j.poster_id = p.id and j.moderation_status = 'approved'),
    p.last_active_at
  from public.profiles p
  where p.id = p_user_id
    and p.account_status = 'active'
    and (select auth.uid()) is not null;
$$;

revoke execute on function public.poster_summary(uuid) from public, anon;
grant execute on function public.poster_summary(uuid) to authenticated;
