-- Admin sees everything that happens in the app (owner feedback
-- 2026-12-15): one activity feed, every job with its applicants, payment
-- and chats, every chat's messages, every money movement, and every review.
-- Read-only; every function checks private.require_admin(). No KTP data.

-- What happened lately, newest first: sign-ups, posted jobs, applications,
-- payments, finished work, reviews, reports and withdrawals.
create or replace function public.admin_activity(p_limit integer default 200)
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
  select coalesce(jsonb_agg(to_jsonb(a) order by a.at desc), '[]'::jsonb)
  into v_result
  from (
    select * from (
      select 'user_joined' as kind, p.created_at as at, p.full_name as actor,
        p.district_name as title, null::bigint as amount, null::uuid as job_id
      from public.profiles p
      union all
      select 'job_posted', j.created_at, p.full_name, j.title,
        j.total_wage, j.id
      from public.jobs j join public.profiles p on p.id = j.poster_id
      where j.status <> 'draft'
      union all
      select 'application', a.created_at, p.full_name, j.title,
        a.agreed_wage, j.id
      from public.applications a
      join public.profiles p on p.id = a.worker_id
      join public.jobs j on j.id = a.job_id
      union all
      select 'payment_paid', pay.paid_at, p.full_name, j.title,
        pay.total_amount, j.id
      from public.payments pay
      join public.jobs j on j.id = pay.job_id
      join public.profiles p on p.id = j.poster_id
      where pay.status = 'paid'
      union all
      select 'work_done', a.completed_at, p.full_name, j.title,
        a.agreed_wage, j.id
      from public.applications a
      join public.profiles p on p.id = a.worker_id
      join public.jobs j on j.id = a.job_id
      where a.completed_at is not null
      union all
      select 'review', r.created_at, p.full_name, j.title,
        r.rating::bigint, j.id
      from public.reviews r
      join public.profiles p on p.id = r.reviewer_id
      join public.jobs j on j.id = r.job_id
      union all
      select 'report', r.created_at, p.full_name, r.category, null, null
      from public.reports r join public.profiles p on p.id = r.reporter_id
      union all
      select 'payout', po.created_at, p.full_name, po.destination_type,
        po.amount, null
      from public.payouts po join public.profiles p on p.id = po.user_id
    ) e
    where e.at is not null
    order by e.at desc
    limit greatest(1, least(coalesce(p_limit, 200), 500))
  ) a;
  return v_result;
end;
$$;

-- Every job (any status), newest first, optionally by status or title.
create or replace function public.admin_all_jobs(
  p_status text default null,
  p_query text default null
)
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
  select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc), '[]'::jsonb)
  into v_result
  from (
    select j.id as job_id, j.title, j.category_slug, j.district_name,
      j.status, j.moderation_status, j.workers_needed, j.wage_per_worker,
      j.total_wage, j.start_at, j.created_at, p.full_name as poster_name,
      (select count(*)::int from public.applications a where a.job_id = j.id)
        as applicants,
      (select count(*)::int from public.applications a
        where a.job_id = j.id and a.status = 'accepted') as accepted,
      (select pay.status from public.payments pay where pay.job_id = j.id)
        as payment_status
    from public.jobs j join public.profiles p on p.id = j.poster_id
    where (coalesce(p_status, '') = '' or j.status = p_status)
      and (coalesce(trim(p_query), '') = ''
        or strpos(lower(j.title || ' ' || p.full_name || ' ' || j.district_name),
                  lower(trim(p_query))) > 0)
    order by j.created_at desc
    limit 300
  ) x;
  return v_result;
end;
$$;

-- One job in full: the job, everyone who applied, the payment and the chats.
create or replace function public.admin_job_detail(p_job_id uuid)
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
    'job', to_jsonb(j) || jsonb_build_object('poster_name', p.full_name),
    'applications', coalesce((
      select jsonb_agg(jsonb_build_object(
        'worker_name', w.full_name,
        'status', a.status,
        'work_status', a.work_status,
        'agreed_wage', a.agreed_wage,
        'created_at', a.created_at) order by a.created_at)
      from public.applications a join public.profiles w on w.id = a.worker_id
      where a.job_id = j.id), '[]'::jsonb),
    'payment', (
      select jsonb_build_object(
        'status', pay.status,
        'total_amount', pay.total_amount,
        'service_fee', pay.service_fee,
        'paid_at', pay.paid_at,
        'created_at', pay.created_at)
      from public.payments pay where pay.job_id = j.id),
    'threads', coalesce((
      select jsonb_agg(jsonb_build_object(
        'thread_id', t.id,
        'worker_name', w.full_name,
        'messages', (select count(*) from public.messages m where m.thread_id = t.id),
        'last_at', (select max(m.created_at) from public.messages m
          where m.thread_id = t.id)) order by t.created_at)
      from public.chat_threads t join public.profiles w on w.id = t.worker_id
      where t.job_id = j.id), '[]'::jsonb)
  ) into v_result
  from public.jobs j join public.profiles p on p.id = j.poster_id
  where j.id = p_job_id;
  if v_result is null then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  return v_result;
end;
$$;

-- Every chat, latest message first.
create or replace function public.admin_threads()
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
  select coalesce(jsonb_agg(to_jsonb(x) order by x.last_at desc nulls last), '[]'::jsonb)
  into v_result
  from (
    select t.id as thread_id, j.title as job_title,
      e.full_name as employer_name, w.full_name as worker_name,
      (select count(*)::int from public.messages m where m.thread_id = t.id)
        as messages,
      coalesce((select max(m.created_at) from public.messages m
        where m.thread_id = t.id), t.created_at) as last_at
    from public.chat_threads t
    join public.jobs j on j.id = t.job_id
    join public.profiles e on e.id = t.employer_id
    join public.profiles w on w.id = t.worker_id
    order by last_at desc
    limit 300
  ) x;
  return v_result;
end;
$$;

-- One chat's messages, oldest first (voice notes show as a label only).
create or replace function public.admin_thread_messages(p_thread_id uuid)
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
  select coalesce(jsonb_agg(jsonb_build_object(
      'sender_name', p.full_name,
      'from_employer', m.sender_id = t.employer_id,
      'kind', m.kind,
      'body', m.body,
      'offered_wage', m.offered_wage,
      'offer_status', m.offer_status,
      'created_at', m.created_at) order by m.created_at), '[]'::jsonb)
  into v_result
  from public.messages m
  join public.chat_threads t on t.id = m.thread_id
  join public.profiles p on p.id = m.sender_id
  where m.thread_id = p_thread_id;
  return v_result;
end;
$$;

-- Every money movement: QRIS payments, wallet entries and withdrawals.
create or replace function public.admin_transactions()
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
  select coalesce(jsonb_agg(to_jsonb(x) order by x.at desc), '[]'::jsonb)
  into v_result
  from (
    select * from (
      select 'payment' as kind, pay.status, p.full_name as user_name,
        j.title as job_title, pay.total_amount as amount,
        coalesce(pay.paid_at, pay.created_at) as at
      from public.payments pay
      join public.jobs j on j.id = pay.job_id
      join public.profiles p on p.id = j.poster_id
      union all
      select l.entry_type, null, p.full_name, j.title, l.amount, l.created_at
      from public.wallet_ledger l
      join public.profiles p on p.id = l.wallet_user_id
      left join public.jobs j on j.id = l.job_id
      where l.entry_type <> 'payout'
      union all
      select 'payout', po.status, p.full_name, po.destination_type,
        -po.amount, po.created_at
      from public.payouts po join public.profiles p on p.id = po.user_id
    ) t
    order by t.at desc
    limit 300
  ) x;
  return v_result;
end;
$$;

-- Every review, hidden or not, newest first.
create or replace function public.admin_reviews()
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
  select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc), '[]'::jsonb)
  into v_result
  from (
    select r.rating, r.comment, r.reviewer_role, r.created_at,
      r.visible_at <= now() as visible,
      a.full_name as reviewer_name, b.full_name as reviewee_name,
      j.title as job_title
    from public.reviews r
    join public.profiles a on a.id = r.reviewer_id
    join public.profiles b on b.id = r.reviewee_id
    join public.jobs j on j.id = r.job_id
    order by r.created_at desc
    limit 300
  ) x;
  return v_result;
end;
$$;

revoke execute on function public.admin_activity(integer) from public, anon;
revoke execute on function public.admin_all_jobs(text, text) from public, anon;
revoke execute on function public.admin_job_detail(uuid) from public, anon;
revoke execute on function public.admin_threads() from public, anon;
revoke execute on function public.admin_thread_messages(uuid) from public, anon;
revoke execute on function public.admin_transactions() from public, anon;
revoke execute on function public.admin_reviews() from public, anon;
grant execute on function public.admin_activity(integer) to authenticated;
grant execute on function public.admin_all_jobs(text, text) to authenticated;
grant execute on function public.admin_job_detail(uuid) to authenticated;
grant execute on function public.admin_threads() to authenticated;
grant execute on function public.admin_thread_messages(uuid) to authenticated;
grant execute on function public.admin_transactions() to authenticated;
grant execute on function public.admin_reviews() to authenticated;
