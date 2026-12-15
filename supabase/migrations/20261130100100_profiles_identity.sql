-- Milestone 2 / part 2: profiles, private identity data, skills, experience.
-- PRD Bab 7.1, 12 (User, Profile, Skill, Experience, Certification); BR-01.

-- ---------------------------------------------------------------------------
-- profiles: what other signed-in users may see. 1:1 with auth.users.
-- ---------------------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null default '' check (char_length(full_name) <= 120),
  district_name text check (char_length(district_name) <= 120),
  about text check (char_length(about) <= 2000),
  education_level text check (char_length(education_level) <= 60),
  -- Default radius; the user changes it in settings (F-AI-04).
  max_distance_km integer not null default 10 check (max_distance_km between 1 and 100),
  preferred_job_types text[] not null default array['daily', 'contract']
    check (preferred_job_types <@ array['daily', 'contract']),
  green_interest boolean not null default false,
  verification_status text not null default 'unverified'
    check (verification_status in ('unverified', 'pending_review', 'verified', 'rejected')),
  account_status text not null default 'active'
    check (account_status in ('active', 'suspended', 'banned')),
  is_admin boolean not null default false,
  rating_avg numeric(3, 2) check (rating_avg between 1 and 5),
  rating_count integer not null default 0 check (rating_count >= 0),
  jobs_completed integer not null default 0 check (jobs_completed >= 0),
  green_jobs_completed integer not null default 0 check (green_jobs_completed >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function private.set_updated_at();

-- Optional gender, only for aggregate SDG 5 statistics. Never read by any
-- matching or ranking function (F-AI-05 forbidden factors).
create table public.profile_demographics (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  gender text check (gender in ('female', 'male')),
  updated_at timestamptz not null default now()
);

create trigger profile_demographics_set_updated_at
  before update on public.profile_demographics
  for each row execute function private.set_updated_at();

-- Exact home point. Owner only; distance is computed server-side.
create table public.profile_locations (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  home_point extensions.geography(point, 4326) not null,
  updated_at timestamptz not null default now()
);

create index profile_locations_home_point_idx
  on public.profile_locations using gist (home_point);

create trigger profile_locations_set_updated_at
  before update on public.profile_locations
  for each row execute function private.set_updated_at();

-- ---------------------------------------------------------------------------
-- Sensitive identity data (KTP). Never reachable from the app.
-- ---------------------------------------------------------------------------
create table private.identity_verifications (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  -- HMAC-SHA256 of the NIK with a server secret; one NIK per account.
  nik_hash text not null unique,
  full_name_ocr text not null,
  birth_date date not null,
  ktp_image_path text,
  selfie_image_path text,
  -- Face match / liveness is simulated in the prototype (Langkah 0, no. 13).
  face_match_simulated boolean not null default true,
  status text not null
    check (status in ('pending_review', 'verified', 'rejected')),
  review_note text,
  reviewed_by uuid references public.profiles (id),
  reviewed_at timestamptz,
  ktp_deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table private.identity_verifications enable row level security;
create index identity_verifications_reviewed_by_idx
  on private.identity_verifications (reviewed_by);

create trigger identity_verifications_set_updated_at
  before update on private.identity_verifications
  for each row execute function private.set_updated_at();

-- ---------------------------------------------------------------------------
-- Skills, experience, certifications (F-AI-01, F-AI-02, F-AI-03 inputs).
-- ---------------------------------------------------------------------------
create table public.skills (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 80),
  level text check (level in ('beginner', 'intermediate', 'expert')),
  source text not null default 'manual'
    check (source in ('chatbot', 'manual', 'verified')),
  created_at timestamptz not null default now()
);

create index skills_user_id_idx on public.skills (user_id);

create table public.experiences (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  title text not null check (char_length(title) between 1 and 120),
  description text check (char_length(description) <= 2000),
  duration_months integer check (duration_months between 0 and 720),
  -- PRD F-AI-02: max 10 photos per project.
  photo_paths text[] not null default '{}' check (cardinality(photo_paths) <= 10),
  verified_by_upahgo boolean not null default false,
  job_id uuid, -- FK added with the jobs table
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index experiences_user_id_idx on public.experiences (user_id);
create index experiences_job_id_idx on public.experiences (job_id);

create trigger experiences_set_updated_at
  before update on public.experiences
  for each row execute function private.set_updated_at();

create table public.certifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 120),
  issuer text check (char_length(issuer) <= 120),
  year integer check (year between 1950 and 2100),
  file_path text,
  created_at timestamptz not null default now()
);

create index certifications_user_id_idx on public.certifications (user_id);

create table public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  token text not null unique,
  platform text not null default 'android' check (platform = 'android'),
  updated_at timestamptz not null default now()
);

create index device_tokens_user_id_idx on public.device_tokens (user_id);

-- ---------------------------------------------------------------------------
-- Helpers used by policies. SECURITY DEFINER so they read past RLS without
-- recursion; each one only answers about the calling user.
-- ---------------------------------------------------------------------------
create or replace function private.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select p.is_admin from public.profiles p where p.id = (select auth.uid())),
    false
  );
$$;

-- BR-01: only verified, active, adult users may post, apply, pay, withdraw.
create or replace function private.is_active_verified(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = p_user_id
      and p.verification_status = 'verified'
      and p.account_status = 'active'
  );
$$;

grant execute on function private.is_admin() to authenticated;
grant execute on function private.is_active_verified(uuid) to authenticated;
grant usage on schema private to authenticated;

-- ---------------------------------------------------------------------------
-- New auth user -> profile + wallet (wallets table comes in part 5; the
-- wallet insert is added there by replacing this function).
-- ---------------------------------------------------------------------------
create or replace function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id) values (new.id);
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function private.handle_new_user();

-- ---------------------------------------------------------------------------
-- KTP verification result (called by the verification Edge Function with
-- the service role). BR-01: under 18 is always rejected.
-- Returns the resulting status.
-- ---------------------------------------------------------------------------
create or replace function private.record_identity_verification(
  p_user_id uuid,
  p_nik_hash text,
  p_full_name text,
  p_birth_date date,
  p_ktp_image_path text,
  p_selfie_image_path text,
  p_needs_manual_review boolean
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status text;
  v_note text;
begin
  if p_birth_date > (private.today_wib() - interval '18 years')::date then
    v_status := 'rejected';
    v_note := 'under_18';
  elsif p_needs_manual_review then
    v_status := 'pending_review';
  else
    v_status := 'verified';
  end if;

  begin
    insert into private.identity_verifications as iv (
      user_id, nik_hash, full_name_ocr, birth_date,
      ktp_image_path, selfie_image_path, status, review_note
    )
    values (
      p_user_id, p_nik_hash, p_full_name, p_birth_date,
      p_ktp_image_path, p_selfie_image_path, v_status, v_note
    )
    on conflict (user_id) do update
      set nik_hash = excluded.nik_hash,
          full_name_ocr = excluded.full_name_ocr,
          birth_date = excluded.birth_date,
          ktp_image_path = excluded.ktp_image_path,
          selfie_image_path = excluded.selfie_image_path,
          status = excluded.status,
          review_note = excluded.review_note,
          reviewed_by = null,
          reviewed_at = null;
  exception when unique_violation then
    -- The NIK already belongs to another account (PRD 7.1).
    raise exception 'nik_already_registered' using errcode = 'P0001';
  end;

  update public.profiles
  set verification_status = v_status,
      full_name = case when v_status = 'verified' then p_full_name else full_name end
  where id = p_user_id;

  return v_status;
end;
$$;

revoke execute on function private.record_identity_verification(uuid, text, text, date, text, text, boolean)
  from public, anon, authenticated;
grant execute on function private.record_identity_verification(uuid, text, text, date, text, text, boolean)
  to service_role;

-- ---------------------------------------------------------------------------
-- Row Level Security and grants.
-- Supabase grants everything to anon/authenticated by default; start from
-- nothing and grant only what each table needs.
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.profile_demographics enable row level security;
alter table public.profile_locations enable row level security;
alter table public.skills enable row level security;
alter table public.experiences enable row level security;
alter table public.certifications enable row level security;
alter table public.device_tokens enable row level security;

revoke all on public.profiles, public.profile_demographics, public.profile_locations,
  public.skills, public.experiences, public.certifications, public.device_tokens
  from anon, authenticated;

-- profiles: anyone signed in reads; owner edits profile fields only.
grant select on public.profiles to authenticated;
grant update (full_name, district_name, about, education_level, max_distance_km,
  preferred_job_types, green_interest) on public.profiles to authenticated;

create policy profiles_select on public.profiles
  for select to authenticated using (true);
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- Owner-only tables.
grant select, insert, update, delete on public.profile_demographics to authenticated;
create policy profile_demographics_own on public.profile_demographics
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

grant select, insert, update, delete on public.profile_locations to authenticated;
create policy profile_locations_own on public.profile_locations
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

grant select, insert, update, delete on public.device_tokens to authenticated;
create policy device_tokens_own on public.device_tokens
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- Skills: public to signed-in users; owner writes, never as "verified".
grant select, delete on public.skills to authenticated;
grant insert (user_id, name, level, source) on public.skills to authenticated;
grant update (name, level) on public.skills to authenticated;

create policy skills_select on public.skills
  for select to authenticated using (true);
create policy skills_insert_own on public.skills
  for insert to authenticated
  with check (user_id = (select auth.uid()) and source <> 'verified');
create policy skills_update_own on public.skills
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy skills_delete_own on public.skills
  for delete to authenticated using (user_id = (select auth.uid()));

-- Experiences: owner cannot mark them "Terverifikasi UpahGo" or link a job.
grant select, delete on public.experiences to authenticated;
grant insert (user_id, title, description, duration_months, photo_paths)
  on public.experiences to authenticated;
grant update (title, description, duration_months, photo_paths)
  on public.experiences to authenticated;

create policy experiences_select on public.experiences
  for select to authenticated using (true);
create policy experiences_insert_own on public.experiences
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy experiences_update_own on public.experiences
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy experiences_delete_own on public.experiences
  for delete to authenticated using (user_id = (select auth.uid()));

grant select, insert, update, delete on public.certifications to authenticated;
create policy certifications_select on public.certifications
  for select to authenticated using (true);
create policy certifications_insert_own on public.certifications
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy certifications_update_own on public.certifications
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy certifications_delete_own on public.certifications
  for delete to authenticated using (user_id = (select auth.uid()));
