-- PRD 7.8: device tokens for FCM, and the push trigger never blocking a
-- notification when Vault has no Edge Function settings (local database).
begin;
create extension if not exists pgtap with schema extensions;
select plan(8);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-00000000000a', 'a@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-00000000000b', 'b@test.local', 'authenticated', 'authenticated');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}', true);
set local role authenticated;

select throws_ok($$ select public.register_device_token('short') $$,
  'P0001', 'invalid_token', 'A malformed token is refused');
select lives_ok($$ select public.register_device_token('token-of-the-shared-phone-0001') $$,
  'A signed-in user registers this phone');
select is((select count(*)::int from public.device_tokens), 1, 'The user sees their token');

-- The phone changes hands: the next user takes the token over.
reset role;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}', true);
set local role authenticated;
select lives_ok($$ select public.register_device_token('token-of-the-shared-phone-0001') $$,
  'Another user can register the same phone');
reset role;
select is(
  (select user_id::text from public.device_tokens where token = 'token-of-the-shared-phone-0001'),
  '00000000-0000-0000-0000-00000000000b', 'The token now belongs to the new user only');

-- Signing out removes only your own token.
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}', true);
set local role authenticated;
select public.unregister_device_token('token-of-the-shared-phone-0001');
reset role;
select is((select count(*)::int from public.device_tokens), 1, 'Nobody can remove another user''s token');

-- With a token present the push trigger runs; without Vault settings it skips.
select lives_ok(
  $$ select private.notify('00000000-0000-0000-0000-00000000000b', 'review_received', null) $$,
  'A notification is stored even when push cannot be sent');
select is((select count(*)::int from public.notifications), 1, 'The in-app notification exists');

select * from finish();
rollback;
