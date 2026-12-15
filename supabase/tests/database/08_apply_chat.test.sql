-- Applying, wage offers, chat, ranking. B = poster, W1/W2 = workers, C = other.
begin;
create extension if not exists pgtap with schema extensions;
select plan(20);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-00000000000b', 'b@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000d1', 'w1@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000d2', 'w2@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000d3', 'c@test.local', 'authenticated', 'authenticated');
update public.profiles set verification_status = 'verified';
insert into public.skills (user_id, name) values ('00000000-0000-0000-0000-0000000000d2', 'Memasak');
insert into public.jobs (id, poster_id, title, category_slug, district_name, workers_needed,
  job_type, start_at, end_at, working_hours, wage_per_worker, status, moderation_status)
values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-00000000000b', 'Bantu masak',
  'cooking', 'Coblong', 1, 'daily', now() + interval '1 day', now() + interval '1 day 4 hours',
  '08.00-12.00', 100000, 'open', 'approved');

create function pg_temp.login(p_id text) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_id, 'role', 'authenticated')::text, true);
$$;

set local role authenticated;
select pg_temp.login('00000000-0000-0000-0000-0000000000d1');
select lives_ok($$ select public.apply_to_job('00000000-0000-0000-0000-0000000000f1', '{"summary":"x"}') $$, 'W1 applies');
select throws_ok($$ select public.apply_to_job('00000000-0000-0000-0000-0000000000f1', '{}') $$,
  'P0001', 'already_applied', 'Only once');

select pg_temp.login('00000000-0000-0000-0000-00000000000b');
select throws_ok($$ select public.apply_to_job('00000000-0000-0000-0000-0000000000f1', '{}') $$,
  'P0001', 'own_job', 'Not on your own job');

select pg_temp.login('00000000-0000-0000-0000-0000000000d2');
select lives_ok($$ select public.apply_to_job('00000000-0000-0000-0000-0000000000f1', '{}') $$, 'W2 applies');

-- Chat and wage offer from W1.
select pg_temp.login('00000000-0000-0000-0000-0000000000d1');
select lives_ok($$ select public.open_chat('00000000-0000-0000-0000-0000000000f1') $$, 'W1 opens a chat');
select lives_ok($$ select public.offer_wage(
  (select id from public.chat_threads), 120000, gen_random_uuid()) $$, 'W1 offers Rp 120.000');
select throws_ok($$ select public.answer_wage_offer((select id from public.messages), true) $$,
  'P0001', 'not_allowed', 'The worker cannot accept their own offer');

select pg_temp.login('00000000-0000-0000-0000-0000000000d3');
select is((select count(*)::int from public.messages), 0, 'Others cannot read the chat');
select is((select count(*)::int from public.rank_applicants('00000000-0000-0000-0000-0000000000f1')), 0,
  'Only the poster sees applicants');

select pg_temp.login('00000000-0000-0000-0000-00000000000b');
select is((select count(*)::int from public.rank_applicants('00000000-0000-0000-0000-0000000000f1')), 2,
  'Every applicant is listed');
select is((select worker_id from public.rank_applicants('00000000-0000-0000-0000-0000000000f1') limit 1),
  '00000000-0000-0000-0000-0000000000d2'::uuid, 'The matching skill ranks first');

select lives_ok($$ select public.answer_wage_offer((select id from public.messages), true) $$, 'B accepts the offer');
select is((select wage_per_worker from public.jobs), 100000::bigint,
  'The posted wage stays for everyone else');
select is((select agreed_wage from public.applications
  where worker_id = '00000000-0000-0000-0000-0000000000d1'), 120000::bigint, 'Only W1 holds the deal');
select lives_ok($$ select public.respond_application(
  (select id from public.applications where worker_id = '00000000-0000-0000-0000-0000000000d1'), true) $$,
  'B accepts W1');
select is((select status from public.jobs), 'awaiting_payment', 'All slots filled -> awaiting payment (BR-04)');

-- W1 changes their mind before paying (decision 27).
select pg_temp.login('00000000-0000-0000-0000-0000000000d1');
select lives_ok($$ select public.withdraw_application((select id from public.applications)) $$, 'W1 withdraws');
select is((select status from public.jobs), 'open', 'The job reopens');

select pg_temp.login('00000000-0000-0000-0000-0000000000d2');
select is((select needs_wage_reconfirm from public.applications), false,
  'W2 is not asked again: W1''s deal is not W2''s wage');
select is((select agreed_wage from public.applications), 100000::bigint, 'W2 keeps the posted wage');

reset role;
select * from finish();
rollback;
