-- Milestone 2 / part 3: categories, jobs, job locations, applications,
-- invitations, chat. PRD Bab 7.2, 7.3, 7.9, 12; BR-01, BR-02, BR-03, BR-15.

-- ---------------------------------------------------------------------------
-- Job categories. Display names live in the app's ARB files (slug -> label).
-- is_green marks the PRD 7.9 subcategories; only these carry the Hijau label.
-- ---------------------------------------------------------------------------
create table public.job_categories (
  slug text primary key check (slug ~ '^[a-z][a-z_]*$'),
  is_green boolean not null,
  sort_order integer not null unique
);

insert into public.job_categories (slug, is_green, sort_order) values
  ('household_cleaning', false, 10),
  ('cooking', false, 20),
  ('childcare', false, 30),
  ('elderly_care', false, 40),
  ('laundry', false, 50),
  ('shop_assistant', false, 60),
  ('event_helper', false, 70),
  ('moving_labor', false, 80),
  ('construction_painting', false, 90),
  ('waste_management', true, 110),
  ('repair_service', true, 120),
  ('composting', true, 130),
  ('greening', true, 140),
  ('urban_farming', true, 150),
  ('environment_cleanup', true, 160),
  ('other', false, 999);

-- ---------------------------------------------------------------------------
-- Jobs.
-- ---------------------------------------------------------------------------
create table public.jobs (
  id uuid primary key default gen_random_uuid(),
  poster_id uuid not null references public.profiles (id) on delete restrict,
  title text not null check (char_length(title) between 3 and 120),
  category_slug text not null references public.job_categories (slug),
  description text not null default '' check (char_length(description) <= 4000),
  district_name text not null check (char_length(district_name) between 1 and 120),
  workers_needed integer not null check (workers_needed between 1 and 100),
  responsibilities text[] not null default '{}',
  qualifications text[] not null default '{}',
  job_type text not null check (job_type in ('daily', 'contract')),
  start_at timestamptz not null,
  -- Scheduled end; the 48-hour auto-release counts from here (BR-09).
  end_at timestamptz not null,
  working_hours text not null check (char_length(working_hours) between 1 and 60),
  -- Whole Rupiah per worker (BR-02).
  wage_per_worker bigint not null check (wage_per_worker > 0),
  total_wage bigint generated always as (wage_per_worker * workers_needed) stored,
  status text not null default 'draft'
    check (status in ('draft', 'open', 'awaiting_payment', 'in_progress',
                      'completed', 'cancelled', 'expired')),
  moderation_status text not null default 'pending_review'
    check (moderation_status in ('pending_review', 'approved', 'rejected')),
  -- Derived from the category by trigger (BR-15).
  is_green boolean not null default false,
  auto_find_workers boolean not null default false,
  cancel_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint jobs_end_after_start check (end_at > start_at)
);

create index jobs_poster_id_idx on public.jobs (poster_id);
create index jobs_category_slug_idx on public.jobs (category_slug);
create index jobs_open_feed_idx on public.jobs (start_at)
  where status = 'open' and moderation_status = 'approved';

alter table public.experiences
  add constraint experiences_job_id_fkey
  foreign key (job_id) references public.jobs (id) on delete set null;

create trigger jobs_set_updated_at
  before update on public.jobs
  for each row execute function private.set_updated_at();

-- is_green follows the category; edited content goes back to moderation.
create or replace function private.jobs_before_write()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  select c.is_green into new.is_green
  from public.job_categories c
  where c.slug = new.category_slug;

  if tg_op = 'UPDATE'
     and new.status = 'open'
     and (new.title, new.description, new.responsibilities, new.qualifications, new.category_slug)
         is distinct from
         (old.title, old.description, old.responsibilities, old.qualifications, old.category_slug)
  then
    new.moderation_status := 'pending_review';
  end if;

  return new;
end;
$$;

create trigger jobs_before_write
  before insert or update on public.jobs
  for each row execute function private.jobs_before_write();

-- Exact location: poster and accepted workers only (Bab 10, Privasi).
create table public.job_locations (
  job_id uuid primary key references public.jobs (id) on delete cascade,
  point extensions.geography(point, 4326) not null,
  address text not null check (char_length(address) between 1 and 300),
  updated_at timestamptz not null default now()
);

create index job_locations_point_idx on public.job_locations using gist (point);

create trigger job_locations_set_updated_at
  before update on public.job_locations
  for each row execute function private.set_updated_at();

-- "Tidak tertarik" (F-AI-04).
create table public.job_dismissals (
  user_id uuid not null references public.profiles (id) on delete cascade,
  job_id uuid not null references public.jobs (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, job_id)
);

create index job_dismissals_job_id_idx on public.job_dismissals (job_id);

-- ---------------------------------------------------------------------------
-- Applications. Each accepted application is one paid slot.
-- ---------------------------------------------------------------------------
create table public.applications (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references public.jobs (id) on delete restrict,
  worker_id uuid not null references public.profiles (id) on delete restrict,
  cv_snapshot jsonb not null default '{}'::jsonb,
  agreed_wage bigint not null check (agreed_wage > 0),
  status text not null default 'submitted'
    check (status in ('submitted', 'accepted', 'rejected', 'withdrawn')),
  -- BR-03: wage changed after acceptance; worker must agree again.
  needs_wage_reconfirm boolean not null default false,
  work_status text not null default 'not_started'
    check (work_status in ('not_started', 'working', 'completed',
                           'no_show_claimed', 'released', 'refunded')),
  completed_at timestamptz,
  released_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint applications_one_per_worker unique (job_id, worker_id),
  constraint applications_money_only_when_accepted
    check (work_status = 'not_started' or status = 'accepted')
);

create index applications_worker_id_idx on public.applications (worker_id);

create trigger applications_set_updated_at
  before update on public.applications
  for each row execute function private.set_updated_at();

-- BR-03: changing the wage flags accepted workers for re-confirmation.
create or replace function private.jobs_after_wage_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.applications
  set needs_wage_reconfirm = true
  where job_id = new.id
    and status = 'accepted'
    and agreed_wage <> new.wage_per_worker;
  return null;
end;
$$;

create trigger jobs_after_wage_change
  after update of wage_per_worker on public.jobs
  for each row
  when (old.wage_per_worker is distinct from new.wage_per_worker)
  execute function private.jobs_after_wage_change();

-- F-AI-08 (Phase 2): structure only.
create table public.invitations (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references public.jobs (id) on delete cascade,
  worker_id uuid not null references public.profiles (id) on delete cascade,
  wave integer not null check (wave >= 1),
  status text not null default 'sent'
    check (status in ('sent', 'seen', 'accepted', 'rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint invitations_one_per_worker unique (job_id, worker_id)
);

create index invitations_worker_id_idx on public.invitations (worker_id);

create trigger invitations_set_updated_at
  before update on public.invitations
  for each row execute function private.set_updated_at();

-- ---------------------------------------------------------------------------
-- Chat: one thread per job + worker. Phone numbers never leave Auth.
-- ---------------------------------------------------------------------------
create table public.chat_threads (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references public.jobs (id) on delete cascade,
  employer_id uuid not null references public.profiles (id) on delete cascade,
  worker_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint chat_threads_one_per_worker unique (job_id, worker_id),
  constraint chat_threads_two_people check (employer_id <> worker_id)
);

create index chat_threads_employer_id_idx on public.chat_threads (employer_id);
create index chat_threads_worker_id_idx on public.chat_threads (worker_id);

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid not null references public.chat_threads (id) on delete cascade,
  sender_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null check (kind in ('text', 'voice', 'wage_offer')),
  body text check (char_length(body) <= 4000),
  voice_path text,
  offered_wage bigint check (offered_wage > 0),
  offer_status text check (offer_status in ('pending', 'accepted', 'rejected')),
  -- Generated on the phone so a queued offline message is sent once.
  client_message_id uuid not null unique,
  created_at timestamptz not null default now(),
  constraint messages_kind_payload check (
    (kind = 'text' and body is not null and offered_wage is null)
    or (kind = 'voice' and voice_path is not null and offered_wage is null)
    or (kind = 'wage_offer' and offered_wage is not null and offer_status is not null)
  )
);

create index messages_thread_id_created_at_idx on public.messages (thread_id, created_at);
create index messages_sender_id_idx on public.messages (sender_id);

-- ---------------------------------------------------------------------------
-- Policy helpers (SECURITY DEFINER: no RLS recursion between jobs and
-- applications; each answers only about the calling user).
-- ---------------------------------------------------------------------------
create or replace function private.is_job_poster(p_job_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.jobs j
    where j.id = p_job_id and j.poster_id = (select auth.uid())
  );
$$;

create or replace function private.has_applied(p_job_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.applications a
    where a.job_id = p_job_id and a.worker_id = (select auth.uid())
  );
$$;

create or replace function private.is_accepted_worker(p_job_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.applications a
    where a.job_id = p_job_id
      and a.worker_id = (select auth.uid())
      and a.status = 'accepted'
  );
$$;

create or replace function private.is_thread_participant(p_thread_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.chat_threads t
    where t.id = p_thread_id
      and (select auth.uid()) in (t.employer_id, t.worker_id)
  );
$$;

create or replace function private.is_posting_restricted(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  -- Replaced in part 5 once posting_restrictions exists (BR-06).
  select false;
$$;

grant execute on function private.is_job_poster(uuid) to authenticated;
grant execute on function private.has_applied(uuid) to authenticated;
grant execute on function private.is_accepted_worker(uuid) to authenticated;
grant execute on function private.is_thread_participant(uuid) to authenticated;
grant execute on function private.is_posting_restricted(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- RLS and grants.
-- ---------------------------------------------------------------------------
alter table public.job_categories enable row level security;
alter table public.jobs enable row level security;
alter table public.job_locations enable row level security;
alter table public.job_dismissals enable row level security;
alter table public.applications enable row level security;
alter table public.invitations enable row level security;
alter table public.chat_threads enable row level security;
alter table public.messages enable row level security;

revoke all on public.job_categories, public.jobs, public.job_locations,
  public.job_dismissals, public.applications, public.invitations,
  public.chat_threads, public.messages
  from anon, authenticated;

grant select on public.job_categories to authenticated;
create policy job_categories_select on public.job_categories
  for select to authenticated using (true);

-- Jobs: open + approved jobs are public to signed-in users; otherwise only
-- the poster and people who applied see them.
grant select on public.jobs to authenticated;
grant insert (poster_id, title, category_slug, description, district_name,
  workers_needed, responsibilities, qualifications, job_type, start_at, end_at,
  working_hours, wage_per_worker, auto_find_workers)
  on public.jobs to authenticated;
grant update (title, category_slug, description, district_name, workers_needed,
  responsibilities, qualifications, job_type, start_at, end_at, working_hours,
  wage_per_worker, auto_find_workers)
  on public.jobs to authenticated;
grant delete on public.jobs to authenticated;

create policy jobs_select on public.jobs
  for select to authenticated
  using (
    (status = 'open' and moderation_status = 'approved')
    or poster_id = (select auth.uid())
    or (select private.has_applied(id))
  );

-- BR-01 (verified only) and BR-06 (posting restriction). New jobs start as
-- draft + pending_review through column defaults.
create policy jobs_insert_own on public.jobs
  for insert to authenticated
  with check (
    poster_id = (select auth.uid())
    and (select private.is_active_verified((select auth.uid())))
    and not (select private.is_posting_restricted((select auth.uid())))
  );

-- BR-03: editable (wage included) only while draft or open.
create policy jobs_update_own on public.jobs
  for update to authenticated
  using (poster_id = (select auth.uid()) and status in ('draft', 'open'))
  with check (poster_id = (select auth.uid()) and status in ('draft', 'open'));

create policy jobs_delete_own_draft on public.jobs
  for delete to authenticated
  using (poster_id = (select auth.uid()) and status = 'draft');

grant select, insert, delete on public.job_locations to authenticated;
grant update (point, address) on public.job_locations to authenticated;

create policy job_locations_select on public.job_locations
  for select to authenticated
  using ((select private.is_job_poster(job_id)) or (select private.is_accepted_worker(job_id)));
create policy job_locations_write_poster on public.job_locations
  for insert to authenticated
  with check ((select private.is_job_poster(job_id)));
create policy job_locations_update_poster on public.job_locations
  for update to authenticated
  using ((select private.is_job_poster(job_id)))
  with check ((select private.is_job_poster(job_id)));
create policy job_locations_delete_poster on public.job_locations
  for delete to authenticated
  using ((select private.is_job_poster(job_id)));

grant select, insert, delete on public.job_dismissals to authenticated;
create policy job_dismissals_own on public.job_dismissals
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- Applications and invitations: read by the worker and the poster.
-- All writes go through RPC functions (Milestone 7 / Phase 2).
grant select on public.applications to authenticated;
create policy applications_select on public.applications
  for select to authenticated
  using (worker_id = (select auth.uid()) or (select private.is_job_poster(job_id)));

grant select on public.invitations to authenticated;
create policy invitations_select on public.invitations
  for select to authenticated
  using (worker_id = (select auth.uid()) or (select private.is_job_poster(job_id)));

-- Chat: participants only. Plain text/voice may be sent directly; wage
-- offers and their answers go through RPC (Milestone 7).
grant select on public.chat_threads to authenticated;
create policy chat_threads_select on public.chat_threads
  for select to authenticated
  using ((select auth.uid()) in (employer_id, worker_id));

grant select on public.messages to authenticated;
grant insert (thread_id, sender_id, kind, body, voice_path, client_message_id)
  on public.messages to authenticated;

create policy messages_select on public.messages
  for select to authenticated
  using ((select private.is_thread_participant(thread_id)));
create policy messages_insert_own on public.messages
  for insert to authenticated
  with check (
    sender_id = (select auth.uid())
    and kind in ('text', 'voice')
    and (select private.is_thread_participant(thread_id))
  );
