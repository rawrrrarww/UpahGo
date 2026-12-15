-- Work mode (onsite/online/hybrid) and the optional job photo.
begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-0000000000d1', 'd1@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000d2', 'd2@test.local', 'authenticated', 'authenticated');
update public.profiles set verification_status = 'verified', max_distance_km = 3
  where id in ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000d2');
-- The worker lives about 100 km away from the job point.
insert into public.profile_locations (user_id, home_point)
values ('00000000-0000-0000-0000-0000000000d2',
  extensions.st_point(106.8, -6.2)::extensions.geography);

create function pg_temp.post(p_title text, p_mode text, p_lat double precision default -6.89,
  p_lng double precision default 107.61, p_photos text[] default '{}')
returns jsonb language sql as $$
  select public.publish_job(p_title, 'other', '', 'Coblong',
    case when p_lat is null then '' else 'Jl. Contoh 1' end,
    p_lat, p_lng, 1, array['Kerja'], '{}', 'daily',
    now() + interval '1 day', now() + interval '1 day 6 hours', '10.00-16.00', 100000,
    p_mode, p_photos);
$$;

create function pg_temp.edit(p_id uuid, p_mode text, p_lat double precision default -6.89,
  p_lng double precision default 107.61)
returns jsonb language sql as $$
  select public.update_job(p_id, 'Ketik data', 'other', '', 'Coblong',
    case when p_lat is null then '' else 'Jl. Contoh 1' end,
    p_lat, p_lng, 1, array['Kerja'], '{}', 'daily',
    now() + interval '1 day', now() + interval '1 day 6 hours', '10.00-16.00', 100000,
    p_mode, '{}');
$$;

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000d1","role":"authenticated"}', true);
set local role authenticated;

select is(pg_temp.post('Ketik data', 'online', null, null) ->> 'result', 'published',
  'An online job needs no map point');
select is((select work_mode from public.jobs where title = 'Ketik data'), 'online', 'It is stored as online');
select is((select count(*)::int from public.job_locations l join public.jobs j on j.id = l.job_id
  where j.title = 'Ketik data'), 0, 'An online job stores no location');
select throws_ok($$ select pg_temp.post('Servis AC', 'onsite', null, null) $$, 'P0001', 'missing_fields',
  'An onsite job still needs a map point');
select throws_ok($$ select pg_temp.post('Cat pagar', 'onsite', -6.89, 107.61,
  array['00000000-0000-0000-0000-0000000000d2/22222222-2222-2222-2222-222222222222.jpg']) $$, 'P0001', 'bad_photo',
  'A photo in another user''s folder is refused');
select is(pg_temp.post('Cat rumah', 'hybrid', -6.89, 107.61,
  array['00000000-0000-0000-0000-0000000000d1/11111111-1111-1111-1111-111111111111.jpg',
    '00000000-0000-0000-0000-0000000000d1/33333333-3333-3333-3333-333333333333.jpg']) ->> 'result',
  'published', 'A photo in the poster''s own folder is kept');
select is(public.publish_job('Bantu masak', 'other', '', 'Coblong', 'Jl. Contoh 1', -6.89, 107.61, 1,
  array['Masak'], '{}', 'daily', now() + interval '1 day', now() + interval '1 day 6 hours',
  '10.00-16.00', 100000) ->> 'result', 'published', 'The old 15-argument call still works');
select is((select work_mode from public.jobs where title = 'Bantu masak'), 'onsite', 'It defaults to onsite');

select pg_temp.edit((select id from public.jobs where title = 'Ketik data'), 'onsite');
select is((select count(*)::int from public.job_locations l join public.jobs j on j.id = l.job_id
  where j.title = 'Ketik data'), 1, 'Online to onsite stores the location');
select pg_temp.edit((select id from public.jobs where title = 'Ketik data'), 'online', null, null);
select is((select count(*)::int from public.job_locations l join public.jobs j on j.id = l.job_id
  where j.title = 'Ketik data'), 0, 'Onsite to online removes the location');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000d2","role":"authenticated"}', true);
select is((select string_agg(f.title || ':' || f.work_mode, ',' order by f.title)
  from public.job_feed() f where f.poster_id = '00000000-0000-0000-0000-0000000000d1'),
  'Ketik data:online', 'Only the online job reaches a worker outside the radius');
select is((select cardinality(f.photo_paths) from public.job_feed(p_job_id => (select id from public.jobs where title = 'Cat rumah')) f),
  2, 'The feed returns every photo');
select throws_ok($$ select pg_temp.post('Banyak foto', 'onsite', -6.89, 107.61,
  array_fill('00000000-0000-0000-0000-0000000000d1/11111111-1111-1111-1111-111111111111.jpg'::text, array[6])) $$,
  'P0001', 'too_many_photos', 'At most five photos');

reset role;
select * from finish();
rollback;
