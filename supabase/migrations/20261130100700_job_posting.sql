-- Milestone 5: publishing a job (PRD 7.2, F-AI-07; BR-01, BR-06, BR-13, BR-15).

alter table public.ai_conversations drop constraint ai_conversations_feature_check;
alter table public.ai_conversations
  add constraint ai_conversations_feature_check check (feature in ('profile', 'job_post'));

alter table public.jobs add column moderation_note text;

-- Word list for pre-publication moderation. Admins edit it in Studio.
-- 'reject': never published. 'review': held until an admin approves.
create table private.moderation_terms (
  term text primary key,
  action text not null check (action in ('reject', 'review')),
  reason text not null check (reason in ('money_request', 'illegal_work', 'abusive'))
);
alter table private.moderation_terms enable row level security;

insert into private.moderation_terms (term, action, reason) values
  ('biaya pendaftaran', 'reject', 'money_request'),
  ('uang pendaftaran', 'reject', 'money_request'),
  ('biaya administrasi', 'reject', 'money_request'),
  ('biaya admin', 'reject', 'money_request'),
  ('biaya pelatihan', 'reject', 'money_request'),
  ('biaya seragam', 'reject', 'money_request'),
  ('uang jaminan', 'reject', 'money_request'),
  ('uang muka', 'reject', 'money_request'),
  ('deposit', 'reject', 'money_request'),
  ('bayar dulu', 'reject', 'money_request'),
  ('transfer dulu', 'reject', 'money_request'),
  ('judi', 'review', 'illegal_work'),
  ('judol', 'review', 'illegal_work'),
  ('slot gacor', 'review', 'illegal_work'),
  ('narkoba', 'review', 'illegal_work'),
  ('sabu', 'review', 'illegal_work'),
  ('prostitusi', 'review', 'illegal_work'),
  ('pijat plus', 'review', 'illegal_work'),
  ('open bo', 'review', 'illegal_work'),
  ('bangsat', 'review', 'abusive'),
  ('goblok', 'review', 'abusive'),
  ('tolol', 'review', 'abusive'),
  ('kontol', 'review', 'abusive'),
  ('memek', 'review', 'abusive'),
  ('ngentot', 'review', 'abusive');

-- Worst match wins. "tanpa biaya pendaftaran" and "gratis ..." do not count.
create or replace function private.moderate_text(p_text text)
returns table (action text, reason text)
language sql
stable
security definer
set search_path = ''
as $$
  with cleaned as (
    select regexp_replace(
      regexp_replace(lower(coalesce(p_text, '')), '\s+', ' ', 'g'),
      '(tanpa|gratis|bebas|tidak ada|tidak dipungut) (biaya|uang|deposit)( [a-z]+)?', ' ', 'g'
    ) as body
  )
  select t.action, t.reason
  from private.moderation_terms t, cleaned c
  where c.body ~ ('\m' || t.term || '\M')
  order by (t.action = 'reject') desc
  limit 1;
$$;

-- Creates, moderates, and opens a job in one transaction. The app cannot set
-- status or moderation itself.
-- Returns {"result": "published"|"held"|"rejected", "reason"?, "job_id"?}.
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
  p_wage_per_worker bigint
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
    wage_per_worker, status, moderation_status, moderation_note
  )
  values (
    v_user, trim(p_title), p_category_slug, coalesce(trim(p_description), ''),
    trim(p_district_name), p_workers_needed, p_responsibilities,
    coalesce(p_qualifications, '{}'), p_job_type, p_start_at, p_end_at,
    p_working_hours, p_wage_per_worker, 'open',
    case when v_action = 'review' then 'pending_review' else 'approved' end,
    v_reason
  )
  returning id into v_job_id;

  insert into public.job_locations (job_id, point, address)
  values (v_job_id,
    extensions.st_point(p_longitude, p_latitude)::extensions.geography,
    trim(p_address));

  return jsonb_build_object(
    'result', case when v_action = 'review' then 'held' else 'published' end,
    'reason', v_reason,
    'job_id', v_job_id
  );
end;
$$;

revoke execute on function public.publish_job(text, text, text, text, text, double precision,
  double precision, integer, text[], text[], text, timestamptz, timestamptz, text, bigint)
  from public, anon;
grant execute on function public.publish_job(text, text, text, text, text, double precision,
  double precision, integer, text[], text[], text, timestamptz, timestamptz, text, bigint)
  to authenticated;
