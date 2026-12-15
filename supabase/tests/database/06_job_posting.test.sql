-- publish_job: BR-01, BR-13, BR-15, moderation.
begin;
create extension if not exists pgtap with schema extensions;
select plan(10);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-00000000000b', 'b@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-00000000000c', 'c@test.local', 'authenticated', 'authenticated');
update public.profiles set verification_status = 'verified'
  where id = '00000000-0000-0000-0000-00000000000b';

create function pg_temp.post(p_title text, p_category text default 'cooking', p_description text default '')
returns text language sql as $$
  select public.publish_job(p_title, p_category, p_description, 'Coblong', 'Jl. Contoh 1',
    -6.89, 107.61, 2, array['Memasak'], '{}', 'daily',
    now() + interval '1 day', now() + interval '1 day 6 hours', '10.00-16.00', 100000) ->> 'result';
$$;

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}', true);
set local role authenticated;

select is(pg_temp.post('Bantu masak warung'), 'published', 'A clean job is published');
select is((select status || '/' || moderation_status from public.jobs where title = 'Bantu masak warung'),
  'open/approved', 'It is open and approved');
select is((select count(*)::int from public.job_locations), 1, 'The exact location is stored');
select is(pg_temp.post('Kerja gampang', 'other', 'Ada biaya pendaftaran 50rb'), 'rejected',
  'Asking applicants for money is refused (BR-13)');
select is((select count(*)::int from public.jobs where title = 'Kerja gampang'), 0, 'Nothing is stored for it');
select is(pg_temp.post('Jaga stan', 'other', 'Gratis, tanpa biaya pendaftaran'), 'published',
  'Saying there is no fee is fine');
select is(pg_temp.post('Admin judi online', 'other'), 'held', 'Suspected illegal work is held for review');
select is(pg_temp.post('Pilah sampah', 'waste_management'), 'published', 'Green job publishes');
select ok((select is_green from public.jobs where title = 'Pilah sampah'), 'It carries the Hijau label (BR-15)');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000c","role":"authenticated"}', true);
select throws_ok($$ select pg_temp.post('Coba posting') $$, 'P0001', 'not_verified',
  'Unverified users cannot publish (BR-01)');

reset role;
select * from finish();
rollback;
