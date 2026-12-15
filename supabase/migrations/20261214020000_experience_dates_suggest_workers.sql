-- 1. Portfolio projects keep when the work happened (month precision), so the
--    portfolio PDF can show "Januari 2023 - Februari 2023". Both optional;
--    a missing end means the work is still going on.
alter table public.experiences
  add column started_on date,
  add column ended_on date,
  add constraint experiences_dates_order
    check (ended_on is null or started_on is null or ended_on >= started_on);

grant insert (started_on, ended_on) on public.experiences to authenticated;
grant update (started_on, ended_on) on public.experiences to authenticated;

-- 2. "Posting dan cari pekerja" (F-AI-08): the poster sees the matching
--    workers at once, best first, with the reason (skills and portfolio that
--    match). Same rule-based engine as the invitation waves (match_workers);
--    never uses gender, religion, ethnicity, photo, marital status or age.
create or replace function public.suggest_workers(p_job_id uuid)
returns table (
  worker_id uuid,
  full_name text,
  avatar_path text,
  rating_avg numeric,
  rating_count integer,
  jobs_completed integer,
  score integer,
  distance_km numeric,
  matched_skills text[],
  matched_experiences text[],
  invited boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_job public.jobs%rowtype;
  v_haystack text;
begin
  select * into v_job from public.jobs where id = p_job_id;
  if not found or v_job.poster_id <> (select auth.uid()) then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  v_haystack := concat_ws(' ', v_job.title, v_job.description,
    array_to_string(v_job.responsibilities, ' '),
    array_to_string(v_job.qualifications, ' '),
    (select string_agg(k.keyword, ' ') from public.category_keywords k
      where k.category_slug = v_job.category_slug));

  return query
  select m.worker_id, p.full_name, p.avatar_path, p.rating_avg, p.rating_count,
    p.jobs_completed, m.score, m.km,
    coalesce((select array_agg(s.name order by s.name) from public.skills s
      where s.user_id = m.worker_id and private.shares_word(s.name, v_haystack)), '{}'),
    coalesce((select array_agg(e.title order by e.title) from public.experiences e
      where e.user_id = m.worker_id and private.shares_word(e.title, v_haystack)), '{}'),
    exists (select 1 from public.invitations i
      where i.job_id = p_job_id and i.worker_id = m.worker_id)
  from private.match_workers(p_job_id) m
  join public.profiles p on p.id = m.worker_id
  where not exists (select 1 from public.applications a
    where a.job_id = p_job_id and a.worker_id = m.worker_id)
  order by m.score desc, m.km asc
  limit 30;
end;
$$;

-- The poster invites one worker from that list by hand. Same limits as the
-- waves: open and approved job, worker accepts invitations, at most 10
-- invitations per worker per day. The worker still decides (Terima/Tolak).
create or replace function public.invite_worker(p_job_id uuid, p_worker_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job public.jobs%rowtype;
  v_wave integer;
begin
  select * into v_job from public.jobs where id = p_job_id for update;
  if not found or v_job.poster_id <> (select auth.uid()) then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  if v_job.status <> 'open' or v_job.moderation_status <> 'approved'
     or v_job.start_at <= now() then
    raise exception 'job_not_live' using errcode = 'P0001';
  end if;
  if not exists (select 1 from private.match_workers(p_job_id) m
      join public.profiles p on p.id = m.worker_id and p.accept_invitations
      where m.worker_id = p_worker_id) then
    raise exception 'not_allowed' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.invitations
      where job_id = p_job_id and worker_id = p_worker_id)
     or exists (select 1 from public.applications
      where job_id = p_job_id and worker_id = p_worker_id) then
    return;
  end if;
  if (select count(*) from public.invitations i
      where i.worker_id = p_worker_id and i.created_at > now() - interval '1 day') >= 10 then
    raise exception 'invite_limit' using errcode = 'P0001';
  end if;

  select coalesce(max(wave), 1) into v_wave from public.invitations where job_id = p_job_id;
  insert into public.invitations (job_id, worker_id, wave) values (p_job_id, p_worker_id, v_wave);
  perform private.notify(p_worker_id, 'invitation', p_job_id,
    jsonb_build_object('job_title', v_job.title, 'amount', v_job.wage_per_worker));
end;
$$;

revoke execute on function public.suggest_workers(uuid), public.invite_worker(uuid, uuid)
  from public, anon;
grant execute on function public.suggest_workers(uuid), public.invite_worker(uuid, uuid)
  to authenticated;
