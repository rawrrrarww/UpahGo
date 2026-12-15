-- Milestone 3: private KTP/selfie storage and the server-only entry point
-- for recording a verification. PRD 7.1, Bab 10 (KTP encrypted, limited
-- access) for privacy.

-- Private bucket. Files live under "<user_id>/...". Storage encrypts at rest.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('ktp', 'ktp', false, 5242880, array['image/jpeg', 'image/png'])
on conflict (id) do nothing;

-- Users may upload only into their own folder. Nobody reads these files
-- from the app (no select policy): only the service role and admins do.
create policy ktp_insert_own_folder on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'ktp'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- The verification Edge Function runs with the service role and calls this
-- wrapper (the private schema is not exposed through the Data API).
create or replace function public.record_identity_verification(
  p_user_id uuid,
  p_nik_hash text,
  p_full_name text,
  p_birth_date date,
  p_ktp_image_path text,
  p_selfie_image_path text,
  p_needs_manual_review boolean
)
returns text
language sql
security definer
set search_path = ''
as $$
  select private.record_identity_verification(
    p_user_id, p_nik_hash, p_full_name, p_birth_date,
    p_ktp_image_path, p_selfie_image_path, p_needs_manual_review
  );
$$;

revoke execute on function public.record_identity_verification(uuid, text, text, date, text, text, boolean)
  from public, anon, authenticated;
grant execute on function public.record_identity_verification(uuid, text, text, date, text, text, boolean)
  to service_role;
