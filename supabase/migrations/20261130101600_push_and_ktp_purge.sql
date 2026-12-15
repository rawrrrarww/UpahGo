-- Push notifications (PRD 7.8, FCM) and the scheduled KTP purge (Bab 10).
--
-- Both call Edge Functions from the database through pg_net. The project URL
-- and the service role key come from Vault, so nothing secret lives in this
-- file. Set them once per project (SQL Editor):
--
--   select vault.create_secret('https://<ref>.supabase.co', 'project_url');
--   select vault.create_secret('<service role key>', 'service_role_key');
--
-- Without those secrets (local database, tests) the calls are skipped and
-- in-app notifications keep working.

create extension if not exists pg_net with schema extensions;

-- ===========================================================================
-- 1. Device tokens. A phone can change hands, so registering a token moves
--    it to the signed-in user; RLS alone would block taking over the row.
-- ===========================================================================
create or replace function public.register_device_token(p_token text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception 'not_signed_in' using errcode = 'P0001';
  end if;
  if p_token is null or length(p_token) not between 20 and 4096 then
    raise exception 'invalid_token' using errcode = 'P0001';
  end if;
  insert into public.device_tokens (user_id, token)
  values ((select auth.uid()), p_token)
  on conflict (token) do update
    set user_id = excluded.user_id, updated_at = now();
end;
$$;

create or replace function public.unregister_device_token(p_token text)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.device_tokens
  where token = p_token and user_id = (select auth.uid());
$$;

revoke execute on function public.register_device_token(text) from public, anon;
revoke execute on function public.unregister_device_token(text) from public, anon;
grant execute on function public.register_device_token(text) to authenticated;
grant execute on function public.unregister_device_token(text) to authenticated;

-- ===========================================================================
-- 2. Calling an Edge Function from the database. Fire and forget: pg_net
--    sends after the transaction commits, and a failure never blocks the
--    change that caused it.
-- ===========================================================================
create or replace function private.call_edge_function(p_name text, p_body jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_key text;
begin
  select decrypted_secret into v_url
  from vault.decrypted_secrets where name = 'project_url';
  select decrypted_secret into v_key
  from vault.decrypted_secrets where name = 'service_role_key';
  if v_url is null or v_key is null then
    return;
  end if;
  perform net.http_post(
    url := rtrim(v_url, '/') || '/functions/v1/' || p_name,
    body := coalesce(p_body, '{}'::jsonb),
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || v_key
    ),
    timeout_milliseconds := 10000
  );
exception when others then
  -- No Vault or pg_net here, or a bad URL: skip, never fail the caller.
  raise warning 'call_edge_function % skipped: %', p_name, sqlstate;
end;
$$;

revoke execute on function private.call_edge_function(text, jsonb) from public, anon, authenticated;

-- ===========================================================================
-- 3. Every in-app notification also goes out as a push.
-- ===========================================================================
create or replace function private.push_notification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.device_tokens where user_id = new.user_id) then
    perform private.call_edge_function('send-push', jsonb_build_object(
      'user_id', new.user_id,
      'kind', new.kind,
      'job_id', new.job_id,
      'params', new.params
    ));
  end if;
  return null;
end;
$$;

create trigger notifications_push
  after insert on public.notifications
  for each row execute function private.push_notification();

-- ===========================================================================
-- 4. KTP retention (Bab 10): purge photos of final verifications daily.
-- ===========================================================================
select cron.schedule('purge-ktp-files', '0 3 * * *',
  $$select private.call_edge_function('purge-ktp', '{}'::jsonb)$$);
