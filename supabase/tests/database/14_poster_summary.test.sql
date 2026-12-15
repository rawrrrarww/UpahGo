-- poster_summary and touch_last_active.
begin;
create extension if not exists pgtap with schema extensions;
select plan(5);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-0000000000e1', 'e1@test.local', 'authenticated', 'authenticated');
update public.profiles set full_name = 'BUDI', district_name = 'Coblong', verification_status = 'verified'
  where id = '00000000-0000-0000-0000-0000000000e1';

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000e1","role":"authenticated"}', true);
set local role authenticated;

select public.publish_job('Bantu masak', 'cooking', '', 'Coblong', 'Jl. Contoh 1', -6.89, 107.61, 1,
  array['Masak'], '{}', 'daily', now() + interval '1 day', now() + interval '1 day 6 hours',
  '10.00-16.00', 100000);
select public.touch_last_active();

select is((select full_name || '/' || district_name from public.poster_summary('00000000-0000-0000-0000-0000000000e1')),
  'BUDI/Coblong', 'Name and district are shown');
select is((select jobs_posted from public.poster_summary('00000000-0000-0000-0000-0000000000e1')), 1,
  'Posted jobs are counted');
select ok((select last_active_at > now() - interval '1 minute'
  from public.poster_summary('00000000-0000-0000-0000-0000000000e1')), 'Last active is recorded');

reset role;
select set_config('request.jwt.claims', '', true);
set local role anon;
select throws_ok($$ select * from public.poster_summary('00000000-0000-0000-0000-0000000000e1') $$,
  '42501', null, 'Anonymous users cannot read it');
reset role;
select ok(not has_function_privilege('anon', 'public.touch_last_active()', 'execute'),
  'Anonymous users cannot touch');

select * from finish();
rollback;
