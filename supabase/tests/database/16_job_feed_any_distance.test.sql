-- job_feed with the Jarak filter switched off (p_any_distance).
-- A = worker in Coblong with skill "Ngecat rumah", green interest; B = poster.
begin;
create extension if not exists pgtap with schema extensions;
select plan(3);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-00000000000a', 'a@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-00000000000b', 'b@test.local', 'authenticated', 'authenticated');
update public.profiles set green_interest = true, max_distance_km = 10
  where id = '00000000-0000-0000-0000-00000000000a';
insert into public.profile_locations (user_id, home_point) values
  ('00000000-0000-0000-0000-00000000000a', extensions.st_point(107.610, -6.890)::extensions.geography);
insert into public.skills (user_id, name) values ('00000000-0000-0000-0000-00000000000a', 'Ngecat rumah');

create function pg_temp.job(p_id text, p_title text, p_category text, p_lng float, p_start interval default '2 days')
returns void language plpgsql as $$
begin
  insert into public.jobs (id, poster_id, title, category_slug, district_name, workers_needed,
    job_type, start_at, end_at, working_hours, wage_per_worker, status, moderation_status)
  values (p_id::uuid, '00000000-0000-0000-0000-00000000000b', p_title, p_category, 'Coblong', 1,
    'daily', now() + p_start, now() + p_start + interval '4 hours', '08.00-12.00', 100000, 'open', 'approved');
  insert into public.job_locations (job_id, point, address)
  values (p_id::uuid, extensions.st_point(p_lng, -6.890)::extensions.geography, 'Jl. Rahasia');
end $$;

select pg_temp.job('00000000-0000-0000-0000-0000000000f1', 'Cat pagar', 'construction_painting', 107.615);
select pg_temp.job('00000000-0000-0000-0000-0000000000f2', 'Jaga stan', 'shop_assistant', 107.612);
select pg_temp.job('00000000-0000-0000-0000-0000000000f3', 'Pilah sampah', 'waste_management', 107.620);
select pg_temp.job('00000000-0000-0000-0000-0000000000f4', 'Terlalu jauh', 'other', 108.500);
select pg_temp.job('00000000-0000-0000-0000-0000000000f5', 'Sudah lewat', 'other', 107.611, '-1 day');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}', true);
set local role authenticated;

select is((select count(*)::int from public.job_feed() where poster_id = '00000000-0000-0000-0000-00000000000b'), 3, 'With the filter on, far jobs stay hidden');
select is((select count(*)::int from public.job_feed(p_any_distance => true) where poster_id = '00000000-0000-0000-0000-00000000000b'), 4,
  'With it off, the far job shows; past jobs still do not');
select is((select title from public.job_feed(p_any_distance => true) where poster_id = '00000000-0000-0000-0000-00000000000b' order by distance_km desc limit 1),
  'Terlalu jauh', 'and it is the farthest one');

select * from finish();
rollback;
