-- Admin panel as a dashboard (owner feedback 2026-12-14): the list of users,
-- one user's CV, suspend / reactivate, and the queue sizes for the home
-- cards. Every function checks private.require_admin(); nothing here reads
-- KTP data or NIK.

-- Users, newest first, optionally filtered by name or district.
create or replace function public.admin_users(p_query text default null)
returns table (
  user_id uuid,
  full_name text,
  district_name text,
  verification_status text,
  account_status text,
  is_admin boolean,
  rating_avg numeric,
  rating_count integer,
  jobs_completed integer,
  jobs_posted integer,
  applications integer,
  created_at timestamptz,
  last_active_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_admin();
  return query
    select p.id, p.full_name, p.district_name, p.verification_status,
      p.account_status, p.is_admin, p.rating_avg, p.rating_count,
      p.jobs_completed,
      (select count(*)::int from public.jobs j where j.poster_id = p.id),
      (select count(*)::int from public.applications a where a.worker_id = p.id),
      p.created_at, p.last_active_at
    from public.profiles p
    where coalesce(trim(p_query), '') = ''
      or strpos(lower(p.full_name || ' ' || coalesce(p.district_name, '')),
                lower(trim(p_query))) > 0
    order by p.created_at desc
    limit 200;
end;
$$;

-- One user's CV data (the same fields the worker's CV is built from).
create or replace function public.admin_user_cv(p_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_result jsonb;
begin
  perform private.require_admin();
  select jsonb_build_object(
    'name', p.full_name,
    'district', coalesce(p.district_name, ''),
    'summary', coalesce(p.about, ''),
    'education_level', p.education_level,
    'skills', coalesce((select jsonb_agg(s.name order by s.created_at)
      from public.skills s where s.user_id = p.id), '[]'::jsonb),
    'experiences', coalesce((select jsonb_agg(jsonb_build_object(
        'title', e.title,
        'description', coalesce(e.description, ''),
        'duration_months', e.duration_months,
        'photo_paths', to_jsonb(e.photo_paths),
        'verified_by_upahgo', e.verified_by_upahgo) order by e.created_at)
      from public.experiences e where e.user_id = p.id), '[]'::jsonb),
    'certifications', coalesce((select jsonb_agg(c.name order by c.created_at)
      from public.certifications c where c.user_id = p.id), '[]'::jsonb)
  ) into v_result
  from public.profiles p
  where p.id = p_user_id;
  if v_result is null then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  return v_result;
end;
$$;

-- Suspend or reactivate an account by hand (reports still use
-- admin_resolve_report). Bans and deletions are not undone here, and an
-- admin cannot lock themself out. The profiles audit trigger logs it.
create or replace function public.admin_set_account_status(p_user_id uuid, p_status text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_admin();
  if p_status not in ('active', 'suspended') then
    raise exception 'invalid_status' using errcode = 'P0001';
  end if;
  if p_user_id = (select auth.uid()) then
    raise exception 'not_allowed' using errcode = 'P0001';
  end if;
  update public.profiles
  set account_status = p_status
  where id = p_user_id and account_status in ('active', 'suspended');
  if not found then
    raise exception 'not_allowed' using errcode = 'P0001';
  end if;
end;
$$;

-- Dashboard numbers: what waits for the admin, then the totals.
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
    'pending_verifications', (select count(*) from private.identity_verifications
      where status = 'pending_review'),
    'held_jobs', (select count(*) from public.jobs
      where moderation_status = 'pending_review' and status = 'open'),
    'open_reports', (select count(*) from public.reports
      where status in ('open', 'in_review')),
    'open_claims', (select count(*) from public.no_show_claims where status = 'rebutted'),
    'users_total', (select count(*) from public.profiles where account_status <> 'deleted'),
    'verified_users', (select count(*) from public.profiles where verification_status = 'verified'),
    'suspended_users', (select count(*) from public.profiles
      where account_status in ('suspended', 'banned')),
    'jobs_open', (select count(*) from public.jobs
      where status = 'open' and moderation_status = 'approved'),
    'jobs_posted', (select count(*) from public.jobs where status <> 'draft'),
    'jobs_filled', (select count(*) from public.jobs where status in ('in_progress', 'completed')),
    'green_jobs_filled', (select count(*) from public.jobs
      where is_green and status in ('in_progress', 'completed')),
    'green_workers', (select count(*) from public.profiles where green_jobs_completed > 0),
    'payments_paid', (select count(*) from public.payments where status = 'paid'),
    'payments_expired', (select count(*) from public.payments where status = 'expired'),
    'wage_paid_total', (select coalesce(sum(total_amount), 0) from public.payments
      where status = 'paid'),
    'no_show_claims', (select count(*) from public.no_show_claims),
    'reports_total', (select count(*) from public.reports),
    'reports_resolved_48h', (select count(*) from public.reports
      where resolved_at is not null and resolved_at <= created_at + interval '48 hours'),
    'rating_avg', (select round(avg(rating), 2) from public.reviews where visible_at <= now())
  );
end;
$$;

revoke execute on function public.admin_users(text) from public, anon;
revoke execute on function public.admin_user_cv(uuid) from public, anon;
revoke execute on function public.admin_set_account_status(uuid, text) from public, anon;
grant execute on function public.admin_users(text) to authenticated;
grant execute on function public.admin_user_cv(uuid) to authenticated;
grant execute on function public.admin_set_account_status(uuid, text) to authenticated;
