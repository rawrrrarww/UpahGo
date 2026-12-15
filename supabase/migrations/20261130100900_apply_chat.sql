-- Milestone 7: applying, wage offers, chat, CV data, applicant ranking.
-- PRD 7.3, F-AI-03, F-AI-05; BR-01, BR-03; Langkah 0 decisions 26 and 27.

-- BR-03: a wage change asks both accepted and waiting applicants again.
create or replace function private.jobs_after_wage_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.applications
  set needs_wage_reconfirm = (agreed_wage <> new.wage_per_worker)
  where job_id = new.id and status in ('submitted', 'accepted');
  return null;
end;
$$;

-- All slots accepted at the current wage -> waiting for payment (BR-04).
create or replace function private.refresh_job_slots(p_job_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job public.jobs%rowtype;
  v_ready integer;
begin
  select * into v_job from public.jobs where id = p_job_id for update;
  select count(*) into v_ready from public.applications
  where job_id = p_job_id and status = 'accepted' and not needs_wage_reconfirm;

  if v_job.status = 'open' and v_ready >= v_job.workers_needed then
    update public.jobs set status = 'awaiting_payment' where id = p_job_id;
  elsif v_job.status = 'awaiting_payment' and v_ready < v_job.workers_needed then
    update public.jobs set status = 'open' where id = p_job_id;
  end if;
end;
$$;
revoke execute on function private.refresh_job_slots(uuid) from public, anon, authenticated;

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

  -- The applicant agrees to the wage shown now.
  insert into public.applications (job_id, worker_id, cv_snapshot, agreed_wage)
  values (p_job_id, v_user, p_cv, v_job.wage_per_worker)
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

create or replace function public.respond_application(p_application_id uuid, p_accept boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app public.applications%rowtype;
  v_job public.jobs%rowtype;
  v_taken integer;
begin
  select * into v_app from public.applications where id = p_application_id for update;
  if not found or not private.is_job_poster(v_app.job_id) then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  select * into v_job from public.jobs where id = v_app.job_id for update;
  if v_app.status <> 'submitted' or v_job.status <> 'open' then
    raise exception 'not_allowed' using errcode = 'P0001';
  end if;

  if not p_accept then
    update public.applications set status = 'rejected' where id = v_app.id;
    return;
  end if;

  if v_app.needs_wage_reconfirm then
    raise exception 'wage_not_confirmed' using errcode = 'P0001';
  end if;
  select count(*) into v_taken from public.applications
  where job_id = v_job.id and status = 'accepted';
  if v_taken >= v_job.workers_needed then
    raise exception 'slots_full' using errcode = 'P0001';
  end if;

  update public.applications set status = 'accepted' where id = v_app.id;
  perform private.refresh_job_slots(v_job.id);
end;
$$;

-- BR-03: the worker agrees to the new wage, or leaves.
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

-- A worker may leave before the wage is paid (decision 27).
create or replace function public.withdraw_application(p_application_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app public.applications%rowtype;
  v_status text;
begin
  select * into v_app from public.applications where id = p_application_id for update;
  if not found or v_app.worker_id <> (select auth.uid()) then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  select status into v_status from public.jobs where id = v_app.job_id for update;
  if v_app.status not in ('submitted', 'accepted') or v_status not in ('open', 'awaiting_payment') then
    raise exception 'not_allowed' using errcode = 'P0001';
  end if;

  update public.applications set status = 'withdrawn', needs_wage_reconfirm = false
  where id = v_app.id;
  update public.payments set status = 'expired'
  where job_id = v_app.job_id and status = 'pending';
  perform private.refresh_job_slots(v_app.job_id);
end;
$$;

-- One thread per job + worker. Workers open it for an open job; posters only
-- with someone who applied.
create or replace function public.open_chat(p_job_id uuid, p_worker_id uuid default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_job public.jobs%rowtype;
  v_worker uuid := coalesce(p_worker_id, v_user);
  v_id uuid;
begin
  select * into v_job from public.jobs where id = p_job_id;
  if v_user is null or not found or v_worker = v_job.poster_id then
    raise exception 'not_allowed' using errcode = 'P0001';
  end if;

  select id into v_id from public.chat_threads
  where job_id = p_job_id and worker_id = v_worker
    and v_user in (employer_id, worker_id);
  if v_id is not null then
    return v_id;
  end if;

  if not private.is_active_verified(v_user) then
    raise exception 'not_verified' using errcode = 'P0001';
  end if;
  if v_user = v_job.poster_id then
    if not exists (select 1 from public.applications a
      where a.job_id = p_job_id and a.worker_id = v_worker) then
      raise exception 'not_allowed' using errcode = 'P0001';
    end if;
  elsif v_worker <> v_user or v_job.status <> 'open' or v_job.moderation_status <> 'approved' then
    raise exception 'not_allowed' using errcode = 'P0001';
  end if;

  insert into public.chat_threads (job_id, employer_id, worker_id)
  values (p_job_id, v_job.poster_id, v_worker)
  returning id into v_id;
  return v_id;
end;
$$;

-- "Tawaran upah": only the worker, only while the job is open.
create or replace function public.offer_wage(p_thread_id uuid, p_amount bigint, p_client_message_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_thread public.chat_threads%rowtype;
begin
  select * into v_thread from public.chat_threads where id = p_thread_id;
  if not found or v_thread.worker_id <> (select auth.uid()) then
    raise exception 'not_allowed' using errcode = 'P0001';
  end if;
  if p_amount is null or p_amount <= 0 or p_amount > 1000000000 then
    raise exception 'invalid_amount' using errcode = 'P0001';
  end if;
  if not exists (select 1 from public.jobs j where j.id = v_thread.job_id and j.status = 'open') then
    raise exception 'job_closed' using errcode = 'P0001';
  end if;

  update public.messages set offer_status = 'rejected'
  where thread_id = p_thread_id and kind = 'wage_offer' and offer_status = 'pending';
  insert into public.messages (thread_id, sender_id, kind, offered_wage, offer_status, client_message_id)
  values (p_thread_id, v_thread.worker_id, 'wage_offer', p_amount, 'pending', p_client_message_id)
  on conflict (client_message_id) do nothing;
end;
$$;

-- The employer accepts (the job wage changes for every slot, decision 26) or
-- rejects.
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
    update public.jobs set wage_per_worker = v_message.offered_wage
    where id = v_thread.job_id and status = 'open';
    if not found then
      raise exception 'job_closed' using errcode = 'P0001';
    end if;
    -- The worker proposed this wage, so no need to ask them again.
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

-- F-AI-05: every applicant, ranked, with reasons. Documented weights:
--   skills that match the job .......... 15 each, up to 45
--   matching experience ................ 20, plus 1 per 6 months up to 10
--   distance, 15 at 0 km to 0 at 20 km . 0..15
--   rating (average x 2) ............... 0..10
--   jobs completed on UpahGo ........... 1 each, up to 10
-- Never used: gender, religion, ethnicity, photo, marital status, age.
create or replace function public.rank_applicants(p_job_id uuid)
returns table (
  application_id uuid,
  worker_id uuid,
  full_name text,
  status text,
  agreed_wage bigint,
  needs_wage_reconfirm boolean,
  cv jsonb,
  score integer,
  matched_skills text[],
  experience_months integer,
  distance_km numeric,
  rating numeric,
  jobs_completed integer
)
language sql
stable
security definer
set search_path = ''
as $$
  with job as (
    select j.id, l.point,
      concat_ws(' ', j.title, j.description, array_to_string(j.responsibilities, ' '),
        array_to_string(j.qualifications, ' '),
        (select string_agg(k.keyword, ' ') from public.category_keywords k
          where k.category_slug = j.category_slug)) as haystack
    from public.jobs j
    left join public.job_locations l on l.job_id = j.id
    where j.id = p_job_id and j.poster_id = (select auth.uid())
  ),
  applicant as (
    select a.*, p.full_name, p.rating_avg, p.jobs_completed as done,
      coalesce((select array_agg(s.name order by s.name) from public.skills s
        where s.user_id = a.worker_id and private.shares_word(s.name, job.haystack)), '{}') as skills,
      coalesce((select sum(coalesce(e.duration_months, 0))::int from public.experiences e
        where e.user_id = a.worker_id and private.shares_word(e.title, job.haystack)), 0) as months,
      exists (select 1 from public.experiences e
        where e.user_id = a.worker_id and private.shares_word(e.title, job.haystack)) as experienced,
      (select (extensions.st_distance(h.home_point, job.point) / 1000.0)::numeric
        from public.profile_locations h where h.user_id = a.worker_id) as km
    from job
    join public.applications a on a.job_id = job.id and a.status <> 'withdrawn'
    join public.profiles p on p.id = a.worker_id
  )
  select a.id, a.worker_id, a.full_name, a.status, a.agreed_wage, a.needs_wage_reconfirm,
    a.cv_snapshot,
    (least(cardinality(a.skills) * 15, 45)
      + case when a.experienced then 20 + least(a.months / 6, 10) else 0 end
      + case when a.km is null then 0 else greatest(0, round(15 * (1 - a.km / 20)))::int end
      + coalesce(round(a.rating_avg * 2)::int, 0)
      + least(a.done, 10)),
    a.skills, a.months, round(a.km, 1), a.rating_avg, a.done
  from applicant a
  order by 8 desc, a.created_at;
$$;

revoke execute on function public.apply_to_job(uuid, jsonb), public.respond_application(uuid, boolean),
  public.confirm_wage(uuid, boolean), public.withdraw_application(uuid), public.open_chat(uuid, uuid),
  public.offer_wage(uuid, bigint, uuid), public.answer_wage_offer(uuid, boolean),
  public.rank_applicants(uuid) from public, anon;
grant execute on function public.apply_to_job(uuid, jsonb), public.respond_application(uuid, boolean),
  public.confirm_wage(uuid, boolean), public.withdraw_application(uuid), public.open_chat(uuid, uuid),
  public.offer_wage(uuid, bigint, uuid), public.answer_wage_offer(uuid, boolean),
  public.rank_applicants(uuid) to authenticated;

-- Live chat. RLS still limits rows to participants.
alter publication supabase_realtime add table public.messages;

-- Indonesian affixes: "Memasak" must match "masak". A word matches when it
-- appears in the text, a root of 4+ letters from the text appears in it, or
-- it ends with a 3-letter root ("Mengecat" / "cat").
create or replace function private.shares_word(p_needle text, p_haystack text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select exists (
    select 1
    from regexp_split_to_table(lower(coalesce(p_needle, '')), '[^a-z]+') w
    where length(w) >= 3 and (
      strpos(lower(coalesce(p_haystack, '')), w) > 0
      or exists (
        select 1 from regexp_split_to_table(lower(coalesce(p_haystack, '')), '[^a-z]+') h
        where (length(h) >= 4 and strpos(w, h) > 0)
          or (length(h) = 3 and right(w, 3) = h)
      )
    )
  );
$$;
