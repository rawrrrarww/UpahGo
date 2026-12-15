-- Voice messages in chat (PRD 7.3, Bab 10): only chat participants can upload
-- or read audio in the private chat-voice bucket, and voice messages must
-- reference audio inside their own thread folder.
begin;
create extension if not exists pgtap with schema extensions;
select plan(7);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-00000000000b', 'b@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000d1', 'w1@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000d3', 'c@test.local', 'authenticated', 'authenticated');
update public.profiles set verification_status = 'verified';

insert into public.jobs (id, poster_id, title, category_slug, district_name, workers_needed,
  job_type, start_at, end_at, working_hours, wage_per_worker, status, moderation_status)
values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-00000000000b', 'Bantu kebun',
  'greening', 'Coblong', 1, 'daily', now() + interval '1 day', now() + interval '1 day 4 hours',
  '08.00-12.00', 100000, 'open', 'approved');

create function pg_temp.login(p_id text) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_id, 'role', 'authenticated')::text, true);
$$;

set local role authenticated;
select pg_temp.login('00000000-0000-0000-0000-0000000000d1');
select public.apply_to_job('00000000-0000-0000-0000-0000000000f1', '{}');
select public.open_chat('00000000-0000-0000-0000-0000000000f1');

-- Participant can upload and read under "<thread_id>/".
select lives_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('chat-voice', (select id::text from public.chat_threads limit 1) || '/note.m4a', auth.uid()) $$,
  'Participant can upload voice audio to their thread folder');

select is(
  (select count(*)::int from storage.objects where bucket_id = 'chat-voice'),
  1,
  'Participant can read voice audio in their thread folder');

-- Malformed folder is rejected safely without casting error.
select is(
  (select private.can_use_chat_voice('not-a-uuid/note.m4a')),
  false,
  'Malformed folder name is rejected safely');

-- Participant can send a voice message pointing to their thread folder.
select lives_ok(
  $$ insert into public.messages (thread_id, sender_id, kind, voice_path, client_message_id)
     values ((select id from public.chat_threads limit 1), auth.uid(), 'voice',
             (select id::text from public.chat_threads limit 1) || '/note.m4a', gen_random_uuid()) $$,
  'Participant can insert a voice message for their thread');

-- Voice message pointing to a different folder is blocked by RLS.
select throws_ok(
  $$ insert into public.messages (thread_id, sender_id, kind, voice_path, client_message_id)
     values ((select id from public.chat_threads limit 1), auth.uid(), 'voice',
             '00000000-0000-0000-0000-000000000000/other.m4a', gen_random_uuid()) $$,
  '42501', null,
  'Voice message cannot point to another folder');

-- Non-participant cannot read or upload in that thread folder.
select pg_temp.login('00000000-0000-0000-0000-0000000000d3');
select is(
  (select count(*)::int from storage.objects where bucket_id = 'chat-voice'),
  0,
  'Non-participant cannot read voice audio');

select throws_ok(
  $$ insert into storage.objects (bucket_id, name, owner)
     values ('chat-voice', (select id::text from public.chat_threads limit 1) || '/spoof.m4a', auth.uid()) $$,
  '42501', null,
  'Non-participant cannot upload voice audio');

select * from finish();
rollback;
