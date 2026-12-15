-- Job rules: BR-01, BR-02, BR-03, BR-04, BR-06, BR-15, constraints.
-- Users: B = verified employer, A = worker, R = verified but restricted.
begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-00000000000a', 'a@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-00000000000b', 'b@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000cc', 'r@test.local', 'authenticated', 'authenticated');

update public.profiles set verification_status = 'verified'
  where id in ('00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-0000000000cc');
insert into public.posting_restrictions (user_id, reason, restricted_until) values
  ('00000000-0000-0000-0000-0000000000cc', 'unpaid_qris', now() + interval '7 days');

-- ------------------------------------------------------------ B posts a job
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}', true);
set local role authenticated;

-- The app cannot choose the id; the database generates it.
select lives_ok(
  $$ insert into public.jobs (poster_id, title, category_slug, district_name, workers_needed,
       job_type, start_at, end_at, working_hours, wage_per_worker)
     values ('00000000-0000-0000-0000-00000000000b',
       'Pilah sampah bank sampah', 'waste_management', 'Coblong', 3, 'daily',
       now() + interval '1 day', now() + interval '1 day 8 hours', '08.00-16.00', 120000) $$,
  'A verified user can post a job');

-- Pin a known id so later steps can refer to the job.
reset role;
update public.jobs set id = '00000000-0000-0000-0000-0000000000f1'
  where title = 'Pilah sampah bank sampah';
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}', true);
set local role authenticated;

select is((select total_wage from public.jobs where id = '00000000-0000-0000-0000-0000000000f1'),
  360000::bigint, 'Total = wage per worker x workers (BR-02)');
select is((select status || '/' || moderation_status from public.jobs where id = '00000000-0000-0000-0000-0000000000f1'),
  'draft/pending_review', 'New jobs start as draft and wait for moderation');
select is((select is_green from public.jobs where id = '00000000-0000-0000-0000-0000000000f1'),
  true, 'A green category makes the job green (BR-15)');
select throws_ok(
  $$ update public.jobs set is_green = false where id = '00000000-0000-0000-0000-0000000000f1' $$,
  '42501', null, 'The poster cannot set the green label directly');
select throws_ok(
  $$ update public.jobs set status = 'open' where id = '00000000-0000-0000-0000-0000000000f1' $$,
  '42501', null, 'The poster cannot change job status directly');
select throws_ok(
  $$ insert into public.jobs (poster_id, title, category_slug, district_name, workers_needed,
       job_type, start_at, end_at, working_hours, wage_per_worker)
     values ('00000000-0000-0000-0000-00000000000b', 'Salah jam', 'cooking', 'Coblong', 1, 'daily',
       now() + interval '2 days', now() + interval '1 day', '08.00-12.00', 50000) $$,
  '23514', null, 'End time must be after start time');
select throws_ok(
  $$ insert into public.jobs (poster_id, title, category_slug, district_name, workers_needed,
       job_type, start_at, end_at, working_hours, wage_per_worker)
     values ('00000000-0000-0000-0000-00000000000b', 'Gratis', 'cooking', 'Coblong', 1, 'daily',
       now() + interval '1 day', now() + interval '2 days', '08.00-12.00', 0) $$,
  '23514', null, 'Wage must be more than Rp 0');

reset role;

-- Setup as the system: job is open and approved, A is accepted at 120000.
update public.jobs set status = 'open', moderation_status = 'approved'
  where id = '00000000-0000-0000-0000-0000000000f1';
insert into public.applications (job_id, worker_id, agreed_wage, status) values
  ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-00000000000a', 120000, 'accepted');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}', true);
set local role authenticated;

update public.jobs set wage_per_worker = 150000 where id = '00000000-0000-0000-0000-0000000000f1';
select is((select needs_wage_reconfirm from public.applications where job_id = '00000000-0000-0000-0000-0000000000f1'),
  true, 'Changing the wage asks accepted workers to agree again (BR-03)');
select is((select moderation_status from public.jobs where id = '00000000-0000-0000-0000-0000000000f1'),
  'approved', 'A wage-only change does not re-trigger moderation');

update public.jobs set title = 'Pilah sampah plastik' where id = '00000000-0000-0000-0000-0000000000f1';
select is((select moderation_status from public.jobs where id = '00000000-0000-0000-0000-0000000000f1'),
  'pending_review', 'Editing the text of an open job sends it back to moderation');

reset role;
update public.jobs set status = 'awaiting_payment' where id = '00000000-0000-0000-0000-0000000000f1';
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}', true);
set local role authenticated;

update public.jobs set wage_per_worker = 10000 where id = '00000000-0000-0000-0000-0000000000f1';
select is((select wage_per_worker from public.jobs where id = '00000000-0000-0000-0000-0000000000f1'),
  150000::bigint, 'The wage is locked once payment is pending (BR-03)');

reset role;

select throws_ok(
  $$ insert into public.applications (job_id, worker_id, agreed_wage)
     values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-00000000000a', 150000) $$,
  '23505', null, 'One application per worker per job');

insert into public.payments (job_id, total_amount, midtrans_order_id, expires_at) values
  ('00000000-0000-0000-0000-0000000000f1', 450000, 'order-1', now() + interval '10 minutes');
select throws_ok(
  $$ insert into public.payments (job_id, total_amount, midtrans_order_id, expires_at)
     values ('00000000-0000-0000-0000-0000000000f1', 450000, 'order-2', now() + interval '10 minutes') $$,
  '23505', null, 'Only one QRIS per job, ever (BR-04)');

-- ---------------------------------------------------- R is restricted (BR-06)
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000cc","role":"authenticated"}', true);
set local role authenticated;
select throws_ok(
  $$ insert into public.jobs (poster_id, title, category_slug, district_name, workers_needed,
       job_type, start_at, end_at, working_hours, wage_per_worker)
     values ('00000000-0000-0000-0000-0000000000cc', 'Jaga warung', 'shop_assistant', 'Coblong', 1,
       'daily', now() + interval '1 day', now() + interval '2 days', '08.00-12.00', 80000) $$,
  '42501', null, 'A restricted employer cannot post (BR-06)');
reset role;

select * from finish();
rollback;
