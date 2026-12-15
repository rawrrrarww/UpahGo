-- Voice messages in chat (PRD 7.3, Bab 10 "semua fitur inti bisa dipakai
-- dengan suara", Bab 12 Message.tipe = suara). The audio lives in a private
-- bucket under "<thread_id>/<file>"; only the two people in that chat can
-- upload or listen.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('chat-voice', 'chat-voice', false, 5242880, array['audio/mp4', 'audio/aac', 'audio/m4a', 'audio/x-m4a'])
on conflict (id) do nothing;

-- Takes the object name as text so a malformed folder never raises inside a
-- storage policy (policies on storage.objects run for every bucket).
create or replace function private.can_use_chat_voice(p_name text)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_folder text := split_part(p_name, '/', 1);
begin
  if v_folder !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
    return false;
  end if;
  return private.is_thread_participant(v_folder::uuid);
end;
$$;

revoke execute on function private.can_use_chat_voice(text) from public, anon;
grant execute on function private.can_use_chat_voice(text) to authenticated;

create policy chat_voice_insert_participant on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'chat-voice'
    and (select private.can_use_chat_voice(name))
  );

create policy chat_voice_select_participant on storage.objects
  for select to authenticated
  using (
    bucket_id = 'chat-voice'
    and (select private.can_use_chat_voice(name))
  );

-- A voice message must point at audio of its own chat.
drop policy messages_insert_own on public.messages;
create policy messages_insert_own on public.messages
  for insert to authenticated
  with check (
    sender_id = (select auth.uid())
    and kind in ('text', 'voice')
    and (kind <> 'voice' or voice_path like thread_id::text || '/%')
    and (select private.is_thread_participant(thread_id))
  );
