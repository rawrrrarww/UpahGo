-- Milestone 2 / part 1: extensions, private schema, shared helpers.
-- Design: docs/plans/2026-11-30-milestone-2-skema-database.md

create extension if not exists postgis with schema extensions;

-- Internal tables and functions. Not exposed through the Data API.
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to service_role;

-- Functions created later in `private` must not be callable by default.
alter default privileges in schema private revoke execute on functions from public;
alter default privileges in schema private revoke execute on functions from anon, authenticated;

-- Keeps updated_at current on every row update.
create or replace function private.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- "Today" in Indonesia (WIB), used for the 18+ age check (BR-01).
create or replace function private.today_wib()
returns date
language sql
stable
set search_path = ''
as $$
  select (now() at time zone 'Asia/Jakarta')::date;
$$;
