-- F-AI-01: conversation privacy, AI quota, and save_profile rules.
begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-00000000000a', 'a@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-00000000000c', 'c@test.local', 'authenticated', 'authenticated');
insert into public.ai_conversations (user_id, feature) values
  ('00000000-0000-0000-0000-00000000000a', 'profile');

select ok(public.consume_ai_quota('00000000-0000-0000-0000-00000000000a', 2), 'First AI call is allowed');
select ok(public.consume_ai_quota('00000000-0000-0000-0000-00000000000a', 2), 'Second AI call is allowed');
select ok(not public.consume_ai_quota('00000000-0000-0000-0000-00000000000a', 2), 'The daily limit stops the next call');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000c","role":"authenticated"}', true);
set local role authenticated;
select is((select count(*)::int from public.ai_conversations), 0, 'Another user cannot read the conversation');
select throws_ok($$ select public.consume_ai_quota('00000000-0000-0000-0000-00000000000c', 999) $$,
  '42501', null, 'The app cannot touch the quota');

reset role;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}', true);
set local role authenticated;

select throws_ok($$ update public.profiles set onboarded_at = now() $$, '42501', null,
  'onboarded_at cannot be set directly');
select throws_ok(
  $$ select public.save_profile('', 'Coblong', null, null, null, null, '[{"name":"Masak"}]', '[]', '[]') $$,
  'P0001', 'name_required', 'Name is required');
select throws_ok(
  $$ select public.save_profile('Siti', ' ', null, null, null, null, '[{"name":"Masak"}]', '[]', '[]') $$,
  'P0001', 'district_required', 'Domicile is required');
select throws_ok(
  $$ select public.save_profile('Siti', 'Coblong', null, null, null, null, '[{"name":"  "}]', '[]', '[]') $$,
  'P0001', 'skill_required', 'At least one skill is required');
select lives_ok(
  $$ select public.save_profile('Siti', 'Coblong', -6.89, 107.61, 'Rajin', 'smp',
       '[{"name":"Masak","source":"chatbot"},{"name":"masak"},{"name":"Cuci","source":"verified"}]',
       '[{"title":"ART","duration_months":36}]', '[{"name":"Pelatihan boga","year":2024}]') $$,
  'A complete profile saves');
select is((select string_agg(source, ',' order by name) from public.skills), 'manual,chatbot',
  'Duplicate skills merge and nobody can self-verify');
select isnt((select onboarded_at from public.profiles where id = '00000000-0000-0000-0000-00000000000a'), null,
  'Onboarding is marked done');
select is((select count(*)::int from public.profile_locations), 1, 'The home point is stored');

reset role;
select * from finish();
rollback;
