-- Servis/Reparasi leaves the green list; every account gets a last-active time.
begin;
create extension if not exists pgtap with schema extensions;
select plan(3);

select is(
  (select is_green from public.job_categories where slug = 'repair_service'),
  false,
  'Servis/Reparasi is not a green category'
);
select is(
  (select count(*)::int from public.jobs where category_slug = 'repair_service' and is_green),
  0,
  'no repair job keeps the Hijau label'
);
select is(
  (select count(*)::int from public.profiles where last_active_at is null),
  0,
  'every existing account has a last-active time'
);

select * from finish();
rollback;
