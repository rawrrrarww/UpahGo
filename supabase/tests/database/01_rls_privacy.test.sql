-- Privacy and RLS: users only see what the design allows.
-- Users: A = worker (accepted), B = employer (verified), C = stranger.
begin;
create extension if not exists pgtap with schema extensions;
select plan(24);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-00000000000a', 'a@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-00000000000b', 'b@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-00000000000c', 'c@test.local', 'authenticated', 'authenticated');

update public.profiles set verification_status = 'verified', full_name = 'Budi'
  where id = '00000000-0000-0000-0000-00000000000b';

insert into public.profile_locations (user_id, home_point) values
  ('00000000-0000-0000-0000-00000000000a', extensions.st_point(106.8, -6.2)::extensions.geography);
insert into public.profile_demographics (user_id, gender) values
  ('00000000-0000-0000-0000-00000000000a', 'female');

insert into public.jobs (id, poster_id, title, category_slug, district_name, workers_needed,
  job_type, start_at, end_at, working_hours, wage_per_worker)
values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-00000000000b',
  'Cuci piring warung', 'event_helper', 'Coblong', 1, 'daily',
  now() + interval '1 day', now() + interval '1 day 6 hours', '10.00-16.00', 100000);
update public.jobs set status = 'awaiting_payment', moderation_status = 'approved'
  where id = '00000000-0000-0000-0000-0000000000f1';
insert into public.job_locations (job_id, point, address) values
  ('00000000-0000-0000-0000-0000000000f1', extensions.st_point(106.81, -6.21)::extensions.geography, 'Jl. Contoh 1');
insert into public.applications (job_id, worker_id, agreed_wage, status) values
  ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-00000000000a', 100000, 'accepted');
insert into public.chat_threads (id, job_id, employer_id, worker_id) values
  ('00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000f1',
   '00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000a');
insert into public.messages (thread_id, sender_id, kind, body, client_message_id) values
  ('00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-00000000000a', 'text', 'Halo', gen_random_uuid());
insert into public.payments (job_id, total_amount, midtrans_order_id, expires_at) values
  ('00000000-0000-0000-0000-0000000000f1', 100000, 'order-rls-1', now() + interval '10 minutes');

-- ---------------------------------------------------------------- stranger C
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000c","role":"authenticated"}', true);
set local role authenticated;

select is((select count(*)::int from public.profiles where id = '00000000-0000-0000-0000-00000000000a'), 1,
  'C can read A''s public profile');
select is((select count(*)::int from public.profile_locations), 0, 'C cannot read anyone''s home point');
select is((select count(*)::int from public.profile_demographics), 0, 'C cannot read A''s gender');
select is((select count(*)::int from public.wallets), 1, 'C sees only their own wallet');
select is((select count(*)::int from public.jobs), 0, 'C cannot see a job that is not open');
select is((select count(*)::int from public.job_locations), 0, 'C cannot read the exact work address');
select is((select count(*)::int from public.chat_threads), 0, 'C cannot see the A-B chat thread');
select is((select count(*)::int from public.messages), 0, 'C cannot read A-B messages');
select is((select count(*)::int from public.payments), 0, 'C cannot see B''s payment');
select is((select count(*)::int from public.applications), 0, 'C cannot see A''s application');
select throws_ok($$ select * from private.identity_verifications $$, '42501', null,
  'App users cannot read KTP data');
select throws_ok($$ select * from private.audit_logs $$, '42501', null,
  'App users cannot read the audit log');
select throws_ok(
  $$ insert into public.messages (thread_id, sender_id, kind, body, client_message_id)
     values ('00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-00000000000c', 'text', 'x', gen_random_uuid()) $$,
  '42501', null, 'C cannot post into a thread they are not part of');
select throws_ok(
  $$ insert into public.jobs (poster_id, title, category_slug, district_name, workers_needed,
       job_type, start_at, end_at, working_hours, wage_per_worker)
     values ('00000000-0000-0000-0000-00000000000c', 'Bantu pindahan', 'moving_labor', 'Coblong', 1,
       'daily', now() + interval '1 day', now() + interval '2 days', '08.00-12.00', 90000) $$,
  '42501', null, 'Unverified users cannot post a job (BR-01)');

-- ------------------------------------------------------------ accepted worker A
reset role;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}', true);
set local role authenticated;

select is((select count(*)::int from public.job_locations), 1,
  'Accepted worker A can read the exact work address');
select throws_ok($$ update public.profiles set verification_status = 'verified' $$, '42501', null,
  'A cannot mark themselves verified');
select throws_ok($$ update public.profiles set is_admin = true $$, '42501', null,
  'A cannot make themselves admin');
select throws_ok($$ update public.profiles set rating_avg = 5 $$, '42501', null,
  'A cannot set their own rating');
select lives_ok($$ update public.profiles set full_name = 'Siti' where id = '00000000-0000-0000-0000-00000000000a' $$,
  'A can edit their own name');
select throws_ok(
  $$ insert into public.skills (user_id, name, source) values ('00000000-0000-0000-0000-00000000000a', 'Masak', 'verified') $$,
  '42501', null, 'A cannot self-label a skill as verified');
select throws_ok(
  $$ insert into public.messages (thread_id, sender_id, kind, offered_wage, offer_status, client_message_id)
     values ('00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-00000000000a', 'wage_offer', 150000, 'pending', gen_random_uuid()) $$,
  '42501', null, 'Wage offers cannot be inserted directly (RPC only)');
select throws_ok($$ update public.wallets set balance = 1000000 $$, '42501', null,
  'A cannot change their wallet balance');

-- ------------------------------------------------------------------ employer B
reset role;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}', true);
set local role authenticated;

select is((select count(*)::int from public.payments), 1, 'Employer B sees their own payment');

-- ------------------------------------------------------------------------ anon
reset role;
set local role anon;
select throws_ok($$ select * from public.profiles $$, '42501', null,
  'Signed-out visitors cannot read profiles');

reset role;
select * from finish();
rollback;
