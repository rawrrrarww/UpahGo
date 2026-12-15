-- Profile photo. Shown on the profile tab and the poster row; never used by
-- ranking or matching (no face photo in F-AI-04/05/08).

alter table public.profiles add column avatar_path text;

-- Avatars are public like listing photos. Files live under
-- "<user_id>/<uuid>.jpg"; only the owner writes or deletes them.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', true, 2097152, array['image/jpeg', 'image/png'])
on conflict (id) do nothing;

create policy avatars_insert_own_folder on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy avatars_delete_own_folder on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- Sets or clears my photo. Only a file in my own folder is accepted.
create or replace function public.set_avatar(p_path text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    raise exception 'not_signed_in';
  end if;
  if p_path is not null
     and p_path !~ ('^' || v_uid::text || '/[0-9a-f-]{36}\.(jpg|png)$') then
    raise exception 'bad_photo';
  end if;
  update public.profiles set avatar_path = p_path where id = v_uid;
end;
$$;

revoke execute on function public.set_avatar(text) from public, anon;
grant execute on function public.set_avatar(text) to authenticated;

-- poster_summary gains the photo; the return type changes, so drop first.
drop function public.poster_summary(uuid);

create function public.poster_summary(p_user_id uuid)
returns table (
  full_name text,
  district_name text,
  rating_avg numeric,
  rating_count integer,
  jobs_posted integer,
  last_active_at timestamptz,
  avatar_path text
)
language sql
stable
security definer
set search_path = ''
as $$
  select p.full_name, p.district_name, p.rating_avg, p.rating_count,
    (select count(*)::int from public.jobs j
      where j.poster_id = p.id and j.moderation_status = 'approved'),
    p.last_active_at, p.avatar_path
  from public.profiles p
  where p.id = p_user_id
    and p.account_status = 'active'
    and (select auth.uid()) is not null;
$$;

revoke execute on function public.poster_summary(uuid) from public, anon;
grant execute on function public.poster_summary(uuid) to authenticated;
