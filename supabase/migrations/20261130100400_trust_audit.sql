-- Milestone 2 / part 5: reviews, reports, no-show claims, posting
-- restrictions, wage stats, and the audit log.
-- PRD Bab 7.6, 7.7, 10 (Log dan audit), 12; BR-06, BR-11, BR-14.

create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references public.jobs (id) on delete restrict,
  reviewer_id uuid not null references public.profiles (id) on delete cascade,
  reviewee_id uuid not null references public.profiles (id) on delete cascade,
  reviewer_role text not null check (reviewer_role in ('employer', 'worker')),
  rating smallint not null check (rating between 1 and 5),
  comment text check (char_length(comment) <= 1000),
  -- Shown when both sides reviewed, or after 7 days (PRD 7.6).
  visible_at timestamptz not null default (now() + interval '7 days'),
  created_at timestamptz not null default now(),
  -- BR-14: one review per party per transaction.
  constraint reviews_once unique (job_id, reviewer_id, reviewee_id),
  constraint reviews_not_self check (reviewer_id <> reviewee_id)
);

create index reviews_reviewer_id_idx on public.reviews (reviewer_id);
create index reviews_reviewee_id_idx on public.reviews (reviewee_id);

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  target_type text not null check (target_type in ('job', 'user', 'message')),
  target_id uuid not null,
  category text not null check (category in (
    'fraud', 'money_request', 'harassment', 'illegal_work', 'child_labor',
    'fake_identity', 'wage_mismatch', 'wage_not_released', 'green_mislabel', 'other'
  )),
  description text check (char_length(description) <= 2000),
  evidence_paths text[] not null default '{}' check (cardinality(evidence_paths) <= 5),
  status text not null default 'open'
    check (status in ('open', 'in_review', 'actioned', 'dismissed')),
  action_taken text
    check (action_taken in ('warning', 'visibility_reduced', 'suspended', 'banned', 'none')),
  resolution_note text,
  resolved_by uuid references public.profiles (id),
  resolved_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index reports_reporter_id_idx on public.reports (reporter_id);
create index reports_resolved_by_idx on public.reports (resolved_by);
create index reports_target_idx on public.reports (target_type, target_id, created_at);

create trigger reports_set_updated_at
  before update on public.reports
  for each row execute function private.set_updated_at();

-- BR-11: employer claims a worker did not show up; worker has 24 h to rebut.
create table public.no_show_claims (
  id uuid primary key default gen_random_uuid(),
  application_id uuid not null unique references public.applications (id) on delete restrict,
  claimed_by uuid not null references public.profiles (id) on delete restrict,
  claimed_at timestamptz not null default now(),
  rebuttal_deadline timestamptz not null default (now() + interval '24 hours'),
  rebuttal_text text check (char_length(rebuttal_text) <= 2000),
  rebuttal_evidence_paths text[] not null default '{}' check (cardinality(rebuttal_evidence_paths) <= 5),
  rebutted_at timestamptz,
  status text not null default 'open'
    check (status in ('open', 'rebutted', 'upheld', 'dismissed')),
  decided_by uuid references public.profiles (id),
  decided_at timestamptz,
  updated_at timestamptz not null default now()
);

create index no_show_claims_claimed_by_idx on public.no_show_claims (claimed_by);
create index no_show_claims_decided_by_idx on public.no_show_claims (decided_by);

create trigger no_show_claims_set_updated_at
  before update on public.no_show_claims
  for each row execute function private.set_updated_at();

-- BR-06: too many unpaid QRIS in 30 days -> posting blocked for 7 days.
create table public.posting_restrictions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  reason text not null check (reason in ('unpaid_qris')),
  restricted_until timestamptz not null,
  created_at timestamptz not null default now()
);

create index posting_restrictions_user_id_idx
  on public.posting_restrictions (user_id, restricted_until);

create or replace function private.is_posting_restricted(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.posting_restrictions r
    where r.user_id = p_user_id and r.restricted_until > now()
  );
$$;

-- F-AI-06 (Phase 3): structure only.
create table public.wage_stats (
  category_slug text not null references public.job_categories (slug),
  region text not null,
  sample_size integer not null check (sample_size >= 0),
  median_wage bigint check (median_wage > 0),
  p25_wage bigint check (p25_wage > 0),
  p75_wage bigint check (p75_wage > 0),
  updated_at timestamptz not null default now(),
  primary key (category_slug, region)
);

-- ---------------------------------------------------------------------------
-- Audit log (PRD Bab 10): status changes of jobs, payments, work status,
-- reports, claims, and identity verification, with time and actor.
-- ---------------------------------------------------------------------------
create table private.audit_logs (
  id bigint generated always as identity primary key,
  actor_id uuid,
  action text not null,
  entity_type text not null,
  entity_id uuid,
  old_data jsonb,
  new_data jsonb,
  created_at timestamptz not null default now()
);

alter table private.audit_logs enable row level security;
create index audit_logs_entity_idx on private.audit_logs (entity_type, entity_id, created_at);

-- Logs only the watched columns, and only when one of them changed.
-- TG_ARGV: the column names to watch. KTP data is never copied in.
create or replace function private.audit_status_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_old jsonb := '{}'::jsonb;
  v_new jsonb := '{}'::jsonb;
  v_col text;
  v_id uuid;
begin
  foreach v_col in array tg_argv loop
    if tg_op = 'UPDATE' then
      v_old := v_old || jsonb_build_object(v_col, to_jsonb(old) -> v_col);
    end if;
    v_new := v_new || jsonb_build_object(v_col, to_jsonb(new) -> v_col);
  end loop;

  if tg_op = 'UPDATE' and v_old = v_new then
    return null;
  end if;

  v_id := coalesce((to_jsonb(new) ->> 'id')::uuid, (to_jsonb(new) ->> 'user_id')::uuid);

  insert into private.audit_logs (actor_id, action, entity_type, entity_id, old_data, new_data)
  values (
    (select auth.uid()),
    lower(tg_op),
    tg_table_schema || '.' || tg_table_name,
    v_id,
    case when tg_op = 'UPDATE' then v_old end,
    v_new
  );
  return null;
end;
$$;

create trigger jobs_audit
  after insert or update on public.jobs
  for each row execute function private.audit_status_change('status', 'moderation_status');
create trigger payments_audit
  after insert or update on public.payments
  for each row execute function private.audit_status_change('status');
create trigger applications_audit
  after insert or update on public.applications
  for each row execute function private.audit_status_change('status', 'work_status', 'agreed_wage');
create trigger reports_audit
  after insert or update on public.reports
  for each row execute function private.audit_status_change('status', 'action_taken');
create trigger no_show_claims_audit
  after insert or update on public.no_show_claims
  for each row execute function private.audit_status_change('status');
create trigger payouts_audit
  after insert or update on public.payouts
  for each row execute function private.audit_status_change('status', 'amount');
create trigger identity_verifications_audit
  after insert or update on private.identity_verifications
  for each row execute function private.audit_status_change('status');
create trigger profiles_audit
  after update on public.profiles
  for each row execute function private.audit_status_change('verification_status', 'account_status', 'is_admin');

-- ---------------------------------------------------------------------------
-- RLS and grants.
-- ---------------------------------------------------------------------------
alter table public.reviews enable row level security;
alter table public.reports enable row level security;
alter table public.no_show_claims enable row level security;
alter table public.posting_restrictions enable row level security;
alter table public.wage_stats enable row level security;

revoke all on public.reviews, public.reports, public.no_show_claims,
  public.posting_restrictions, public.wage_stats
  from anon, authenticated;

-- Reviews: writer always sees theirs; everyone else after visible_at.
-- Writes through RPC in Milestone 9 (only for completed transactions).
grant select on public.reviews to authenticated;
create policy reviews_select on public.reviews
  for select to authenticated
  using (reviewer_id = (select auth.uid()) or visible_at <= now());

-- Reports: reporter files and reads their own; admins act through functions.
grant select on public.reports to authenticated;
grant insert (reporter_id, target_type, target_id, category, description, evidence_paths)
  on public.reports to authenticated;
create policy reports_select_own on public.reports
  for select to authenticated
  using (reporter_id = (select auth.uid()));
create policy reports_insert_own on public.reports
  for insert to authenticated
  with check (reporter_id = (select auth.uid()));

-- Claims: the employer who claimed and the worker concerned.
grant select on public.no_show_claims to authenticated;
create policy no_show_claims_select on public.no_show_claims
  for select to authenticated
  using (
    claimed_by = (select auth.uid())
    or exists (
      select 1 from public.applications a
      where a.id = application_id and a.worker_id = (select auth.uid())
    )
  );

grant select on public.posting_restrictions to authenticated;
create policy posting_restrictions_select_own on public.posting_restrictions
  for select to authenticated
  using (user_id = (select auth.uid()));

grant select on public.wage_stats to authenticated;
create policy wage_stats_select on public.wage_stats
  for select to authenticated using (true);
