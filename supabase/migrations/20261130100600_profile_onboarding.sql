-- Milestone 4: F-AI-01 profile chatbot. Conversation state, AI consent,
-- daily AI quota, and one transaction that saves the whole profile.
-- Design: docs/plans/2026-11-30-milestone-4-chatbot-profil.md

alter table public.profiles add column onboarded_at timestamptz;

-- One resumable conversation per user and feature.
create table public.ai_conversations (
  user_id uuid not null references public.profiles (id) on delete cascade,
  feature text not null check (feature in ('profile')),
  step text not null default 'name' check (char_length(step) <= 40),
  messages jsonb not null default '[]'::jsonb
    check (jsonb_typeof(messages) = 'array' and pg_column_size(messages) < 65536),
  draft jsonb not null default '{}'::jsonb
    check (jsonb_typeof(draft) = 'object' and pg_column_size(draft) < 65536),
  -- Explicit consent to send answers to the AI provider (UU PDP, PRD Bab 10).
  consented_at timestamptz,
  updated_at timestamptz not null default now(),
  primary key (user_id, feature)
);

create trigger ai_conversations_set_updated_at
  before update on public.ai_conversations
  for each row execute function private.set_updated_at();

alter table public.ai_conversations enable row level security;
revoke all on public.ai_conversations from anon, authenticated;
grant select, insert, update, delete on public.ai_conversations to authenticated;
create policy ai_conversations_own on public.ai_conversations
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
-- The Edge Function reads consent with the service role.
grant select on public.ai_conversations to service_role;

create table private.ai_usage (
  user_id uuid not null references public.profiles (id) on delete cascade,
  day date not null,
  calls integer not null default 0 check (calls >= 0),
  primary key (user_id, day)
);
alter table private.ai_usage enable row level security;

-- Counts one AI call for today (WIB). False once the limit is reached.
create or replace function public.consume_ai_quota(p_user_id uuid, p_limit integer)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_calls integer;
begin
  insert into private.ai_usage as u (user_id, day, calls)
  values (p_user_id, private.today_wib(), 1)
  on conflict (user_id, day) do update
    set calls = u.calls + 1
    where u.calls < p_limit
  returning u.calls into v_calls;
  return v_calls is not null;
end;
$$;
revoke execute on function public.consume_ai_quota(uuid, integer) from public, anon, authenticated;
grant execute on function public.consume_ai_quota(uuid, integer) to service_role;

-- Saves the confirmed profile in one transaction. Required before the home
-- screen: name, domicile, and at least one skill (PRD F-AI-01).
create or replace function public.save_profile(
  p_full_name text,
  p_district_name text,
  p_latitude double precision,
  p_longitude double precision,
  p_about text,
  p_education_level text,
  p_skills jsonb,        -- [{"name": text, "source": "chatbot"|"manual"}]
  p_experiences jsonb,   -- [{"title": text, "description": text?, "duration_months": int?}]
  p_certifications jsonb -- [{"name": text, "issuer": text?, "year": int?}]
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
begin
  if v_user is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if coalesce(trim(p_full_name), '') = '' then
    raise exception 'name_required' using errcode = 'P0001';
  end if;
  if coalesce(trim(p_district_name), '') = '' then
    raise exception 'district_required' using errcode = 'P0001';
  end if;
  if not exists (
    select 1 from jsonb_array_elements(coalesce(p_skills, '[]')) s
    where coalesce(trim(s ->> 'name'), '') <> ''
  ) then
    raise exception 'skill_required' using errcode = 'P0001';
  end if;
  if jsonb_array_length(p_skills) > 30
     or jsonb_array_length(coalesce(p_experiences, '[]')) > 20
     or jsonb_array_length(coalesce(p_certifications, '[]')) > 20 then
    raise exception 'too_many_items' using errcode = 'P0001';
  end if;

  update public.profiles
  set full_name = trim(p_full_name),
      district_name = trim(p_district_name),
      about = nullif(trim(p_about), ''),
      education_level = nullif(trim(p_education_level), ''),
      onboarded_at = coalesce(onboarded_at, now())
  where id = v_user;

  if p_latitude is not null and p_longitude is not null then
    insert into public.profile_locations (user_id, home_point)
    values (v_user, extensions.st_point(p_longitude, p_latitude)::extensions.geography)
    on conflict (user_id) do update set home_point = excluded.home_point;
  end if;

  -- Verified skills and verified or photographed experiences are kept.
  delete from public.skills where user_id = v_user and source <> 'verified';
  insert into public.skills (user_id, name, source)
  select distinct on (lower(trim(s ->> 'name')))
    v_user,
    trim(s ->> 'name'),
    case when s ->> 'source' = 'chatbot' then 'chatbot' else 'manual' end
  from jsonb_array_elements(p_skills) s
  where coalesce(trim(s ->> 'name'), '') <> ''
  order by lower(trim(s ->> 'name')), (s ->> 'source' = 'chatbot') desc nulls last
  on conflict do nothing;

  delete from public.experiences
  where user_id = v_user and not verified_by_upahgo and cardinality(photo_paths) = 0;
  insert into public.experiences (user_id, title, description, duration_months)
  select v_user,
    trim(e ->> 'title'),
    nullif(trim(e ->> 'description'), ''),
    (e ->> 'duration_months')::integer
  from jsonb_array_elements(coalesce(p_experiences, '[]')) e
  where coalesce(trim(e ->> 'title'), '') <> '';

  delete from public.certifications where user_id = v_user and file_path is null;
  insert into public.certifications (user_id, name, issuer, year)
  select v_user,
    trim(c ->> 'name'),
    nullif(trim(c ->> 'issuer'), ''),
    (c ->> 'year')::integer
  from jsonb_array_elements(coalesce(p_certifications, '[]')) c
  where coalesce(trim(c ->> 'name'), '') <> '';
end;
$$;
revoke execute on function public.save_profile(text, text, double precision, double precision, text, text, jsonb, jsonb, jsonb)
  from public, anon;
grant execute on function public.save_profile(text, text, double precision, double precision, text, text, jsonb, jsonb, jsonb)
  to authenticated;
