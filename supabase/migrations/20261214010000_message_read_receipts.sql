-- Read receipts: two grey ticks once sent, orange once the other person
-- has opened the chat. messages is already in the realtime publication, so
-- the sender's open room sees read_at change without polling.

alter table public.messages add column read_at timestamptz;

-- Called by the reader when a room is open. Marks every message from the
-- other person as read; a no-op for anyone outside the thread.
create or replace function public.mark_thread_read(p_thread_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not (select private.is_thread_participant(p_thread_id)) then
    raise exception 'not_allowed' using errcode = 'P0001';
  end if;

  update public.messages
  set read_at = now()
  where thread_id = p_thread_id
    and sender_id <> (select auth.uid())
    and read_at is null;
end;
$$;

revoke execute on function public.mark_thread_read(uuid) from public, anon;
grant execute on function public.mark_thread_read(uuid) to authenticated;
