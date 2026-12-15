-- set_avatar: own folder only; poster_summary returns the photo.
begin;
create extension if not exists pgtap with schema extensions;
select plan(4);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-0000000000a1', 'av1@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000a2', 'av2@test.local', 'authenticated', 'authenticated');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a1","role":"authenticated"}', true);
set local role authenticated;

select lives_ok(
  $$select public.set_avatar('00000000-0000-0000-0000-0000000000a1/11111111-2222-3333-4444-555555555555.jpg')$$,
  'I can set a photo from my own folder'
);
select throws_ok(
  $$select public.set_avatar('00000000-0000-0000-0000-0000000000a2/11111111-2222-3333-4444-555555555555.jpg')$$,
  'bad_photo',
  'not one from someone else''s folder'
);
select is(
  (select avatar_path from public.poster_summary('00000000-0000-0000-0000-0000000000a1')),
  '00000000-0000-0000-0000-0000000000a1/11111111-2222-3333-4444-555555555555.jpg',
  'poster_summary returns the photo'
);
select lives_ok($$select public.set_avatar(null)$$, 'and I can remove it');

select * from finish();
rollback;
