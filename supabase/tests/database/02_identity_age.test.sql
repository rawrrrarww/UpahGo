-- BR-01 and PRD 7.1: 18+ only, one NIK per account, app cannot call it.
begin;
create extension if not exists pgtap with schema extensions;
select plan(11);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-0000000000a1', 'adult@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000a2', 'minor@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000a3', 'review@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000a4', 'dupe@test.local', 'authenticated', 'authenticated');

-- Exactly 18 today (WIB) -> verified.
select is(
  private.record_identity_verification(
    '00000000-0000-0000-0000-0000000000a1', 'hash-adult', 'SITI AMINAH',
    (private.today_wib() - interval '18 years')::date, 'ktp/a1.jpg', 'selfie/a1.jpg', false),
  'verified', 'Turning 18 today is accepted');
select is((select verification_status from public.profiles where id = '00000000-0000-0000-0000-0000000000a1'),
  'verified', 'Profile is marked verified');
select is((select full_name from public.profiles where id = '00000000-0000-0000-0000-0000000000a1'),
  'SITI AMINAH', 'Name is prefilled from the KTP');

-- 17 years and 364 days -> rejected.
select is(
  private.record_identity_verification(
    '00000000-0000-0000-0000-0000000000a2', 'hash-minor', 'ANAK MUDA',
    (private.today_wib() - interval '18 years' + interval '1 day')::date, null, null, false),
  'rejected', 'One day short of 18 is rejected');
select is((select verification_status from public.profiles where id = '00000000-0000-0000-0000-0000000000a2'),
  'rejected', 'Minor profile is marked rejected');
select is((select review_note from private.identity_verifications where user_id = '00000000-0000-0000-0000-0000000000a2'),
  'under_18', 'Rejection reason is recorded');

-- An adult whose OCR result was edited goes to manual review.
select is(
  private.record_identity_verification(
    '00000000-0000-0000-0000-0000000000a3', 'hash-review', 'BUDI',
    (private.today_wib() - interval '30 years')::date, null, null, true),
  'pending_review', 'An edited OCR result goes to manual review');

select throws_ok(
  $$ select private.record_identity_verification(
       '00000000-0000-0000-0000-0000000000a4', 'hash-adult', 'ORANG LAIN',
       '1990-01-01', null, null, false) $$,
  'P0001', 'nik_already_registered', 'The same NIK cannot verify a second account');

select is((select nik_hash from private.identity_verifications where user_id = '00000000-0000-0000-0000-0000000000a1'),
  'hash-adult', 'Only the NIK hash is stored');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a2","role":"authenticated"}', true);
set local role authenticated;
select throws_ok(
  $$ select private.record_identity_verification(
       '00000000-0000-0000-0000-0000000000a2', 'x', 'X', '1990-01-01', null, null, false) $$,
  '42501', null, 'The app cannot verify itself');
select throws_ok(
  $$ select public.record_identity_verification(
       '00000000-0000-0000-0000-0000000000a2', 'x', 'X', '1990-01-01', null, null, false) $$,
  '42501', null, 'The service-role wrapper is closed to the app');
reset role;

select * from finish();
rollback;
