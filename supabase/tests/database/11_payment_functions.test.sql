-- The payment entry points the Edge Functions call (PRD 7.4, 7.5; BR-04,
-- BR-05, BR-06). Only the service role may call them, and the app never does.
-- Users: B = employer, W1 = worker, X = another employer.
begin;
create extension if not exists pgtap with schema extensions;
select plan(30);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-00000000000b', 'b@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-00000000000c', 'x@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000d1', 'w1@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000d2', 'w2@test.local', 'authenticated', 'authenticated');

select private.record_identity_verification('00000000-0000-0000-0000-00000000000b', 'h-b', 'BUDI SANTOSO', '1985-05-05', null, null, false);
select private.record_identity_verification('00000000-0000-0000-0000-00000000000c', 'h-x', 'ANDI PRATAMA', '1987-07-07', null, null, false);
select private.record_identity_verification('00000000-0000-0000-0000-0000000000d1', 'h-w1', 'SITI AMINAH', '1990-01-01', null, null, false);
select private.record_identity_verification('00000000-0000-0000-0000-0000000000d2', 'h-w2', 'RINA WATI', '1995-02-02', null, null, false);

-- One job, 2 slots, Rp 75.000 each, both accepted: slots full.
insert into public.jobs (id, poster_id, title, category_slug, district_name, workers_needed,
  job_type, start_at, end_at, working_hours, wage_per_worker)
values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-00000000000b',
  'Cuci piring warung', 'household_cleaning', 'Coblong', 2, 'daily',
  now() + interval '1 day', now() + interval '1 day 4 hours', '10.00-16.00', 75000);
update public.jobs set status = 'awaiting_payment', moderation_status = 'approved'
  where id = '00000000-0000-0000-0000-0000000000f1';
insert into public.applications (job_id, worker_id, agreed_wage, status) values
  ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000d1', 75000, 'accepted'),
  ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000d2', 75000, 'accepted');

-- ------------------------------------------------- the app cannot call them
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}', true);
set local role authenticated;
select throws_ok($$ select public.prepare_payment('00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-0000000000f1') $$,
  '42501', null, 'The app cannot prepare a payment itself');
select throws_ok($$ select public.finish_payment(gen_random_uuid(), 'https://example.test/qr.png') $$,
  '42501', null, 'The app cannot store a QR image');
select throws_ok($$ select public.record_midtrans_status('order-x', 'tx-x', 'settlement', true, '{}') $$,
  '42501', null, 'The app cannot report a payment status');
reset role;

-- -------------------------------------------------------- prepare_payment
set local role service_role;
select throws_ok($$ select public.prepare_payment('00000000-0000-0000-0000-00000000000c', '00000000-0000-0000-0000-0000000000f1') $$,
  'P0001', 'not_found', 'Only the poster can prepare the QRIS');
select throws_ok($$ select public.prepare_payment('00000000-0000-0000-0000-00000000000b', gen_random_uuid()) $$,
  'P0001', 'not_found', 'An unknown job is refused');

select is(
  (select (public.prepare_payment('00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-0000000000f1') ->> 'amount')::bigint),
  150000::bigint, 'The QRIS amount is the agreed wage of every accepted slot');
select is(
  (select (public.prepare_payment('00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-0000000000f1') ->> 'status')),
  'pending', 'The first QRIS is pending');
select is(
  (select count(*)::int from public.payments where job_id = '00000000-0000-0000-0000-0000000000f1'),
  1, 'BR-04: one QRIS per job, not one per worker');
select is(
  (select expires_at - now() between interval '59 minutes' and interval '60 minutes'
   from public.payments where job_id = '00000000-0000-0000-0000-0000000000f1'),
  true, 'BR-05: the payment link lives for 60 minutes');

-- Asking again returns the same QRIS: never re-issued.
select is(
  (select (public.prepare_payment('00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-0000000000f1') ->> 'existing')),
  'true', 'Asking twice returns the live QRIS instead of a new one');
select is(
  (select count(*)::int from public.payments where job_id = '00000000-0000-0000-0000-0000000000f1'),
  1, 'Still a single payment row after the second ask');

-- --------------------------------------------------------- finish_payment
select lives_ok(
  $$ select public.finish_payment((select id from public.payments where job_id = '00000000-0000-0000-0000-0000000000f1'), 'https://example.test/qr.png') $$,
  'Midtrans''s QR image is stored on the live payment');
select is(
  (select qris_string from public.payments where job_id = '00000000-0000-0000-0000-0000000000f1'),
  'https://example.test/qr.png', 'The app can read the QR image back');

-- -------------------------------------------------- record_midtrans_status
-- Snap offers cards and other methods on one page: a card under fraud review
-- is not paid yet, and one failed or cancelled attempt must not cancel the
-- job while the employer can still pick another method.
select is(
  (select public.record_midtrans_status(
     (select midtrans_order_id from public.payments where job_id = '00000000-0000-0000-0000-0000000000f1'),
     'tx-card', 'capture', true, '{"fraud_status":"challenge"}')),
  'ignored', 'A card capture under fraud review (challenge) is not paid');
select is(
  (select public.record_midtrans_status(
     (select midtrans_order_id from public.payments where job_id = '00000000-0000-0000-0000-0000000000f1'),
     'tx-deny', 'deny', true, '{}')),
  'ignored', 'A denied attempt is recorded but does not close the payment');
select is(
  (select public.record_midtrans_status(
     (select midtrans_order_id from public.payments where job_id = '00000000-0000-0000-0000-0000000000f1'),
     'tx-cancel', 'cancel', true, '{}')),
  'ignored', 'A cancelled attempt is recorded but does not close the payment');
select is(
  (select p.status || '/' || j.status from public.payments p join public.jobs j on j.id = p.job_id
   where p.job_id = '00000000-0000-0000-0000-0000000000f1'),
  'pending/awaiting_payment', 'The employer can still pay with another method');

-- BR-05: an expired QRIS cancels the job and is never re-issued.
select is(
  (select public.record_midtrans_status(
     (select midtrans_order_id from public.payments where job_id = '00000000-0000-0000-0000-0000000000f1'),
     'tx-expired', 'expire', true, '{}')),
  'expired', 'An expire notification closes the QRIS');
select is(
  (select status from public.payments where job_id = '00000000-0000-0000-0000-0000000000f1'),
  'expired', 'The payment is marked expired');
select is(
  (select status || '/' || cancel_reason from public.jobs where id = '00000000-0000-0000-0000-0000000000f1'),
  'cancelled/unpaid_qris', 'The job is cancelled because the QRIS was not paid');
select throws_ok(
  $$ select public.prepare_payment('00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-0000000000f1') $$,
  'P0001', 'not_awaiting_payment', 'BR-05: a new QRIS cannot be issued for a cancelled job');

-- Money for an expired QRIS must reach an admin, not silently vanish.
select is(
  (select public.record_midtrans_status(
     (select midtrans_order_id from public.payments where job_id = '00000000-0000-0000-0000-0000000000f1'),
     'tx-late', 'settlement', true, '{}')),
  'needs_review', 'A settlement after expiry is held for an admin');
select is(
  (select status from public.jobs where id = '00000000-0000-0000-0000-0000000000f1'),
  'cancelled', 'The cancelled job stays cancelled');

-- The same notification twice is stored once (webhook retries).
select is(
  (select public.record_midtrans_status('order-unknown', 'tx-1', 'settlement', true, '{}')),
  'unknown_order', 'An unknown order is recorded but ignored');
select is(
  (select public.record_midtrans_status('order-unknown', 'tx-1', 'settlement', true, '{}')),
  'duplicate', 'The same notification twice changes nothing');
select is(
  (select count(*)::int from public.payment_events where midtrans_order_id = 'order-unknown'),
  1, 'One row per distinct notification');
reset role;

-- A card capture accepted by fraud screening is paid.
insert into public.jobs (id, poster_id, title, category_slug, district_name, workers_needed,
  job_type, start_at, end_at, working_hours, wage_per_worker)
values ('00000000-0000-0000-0000-0000000000f2', '00000000-0000-0000-0000-00000000000b',
  'Angkut barang', 'moving_labor', 'Coblong', 1, 'daily',
  now() + interval '1 day', now() + interval '1 day 4 hours', '08.00-12.00', 90000);
update public.jobs set status = 'awaiting_payment', moderation_status = 'approved'
  where id = '00000000-0000-0000-0000-0000000000f2';
insert into public.applications (job_id, worker_id, agreed_wage, status) values
  ('00000000-0000-0000-0000-0000000000f2', '00000000-0000-0000-0000-0000000000d1', 90000, 'accepted');
set local role service_role;
select is(
  (select (public.prepare_payment('00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-0000000000f2') ->> 'status')),
  'pending', 'A second job gets its own payment link');
select is(
  (select public.record_midtrans_status(
     (select midtrans_order_id from public.payments where job_id = '00000000-0000-0000-0000-0000000000f2'),
     'tx-card-ok', 'capture', true, '{"fraud_status":"accept"}')),
  'paid', 'A card capture accepted by fraud screening is paid');
select is(
  (select status from public.jobs where id = '00000000-0000-0000-0000-0000000000f2'),
  'in_progress', 'The paid job starts');
select is(
  (select public.record_midtrans_status(
     (select midtrans_order_id from public.payments where job_id = '00000000-0000-0000-0000-0000000000f2'),
     'tx-card-ok', 'capture', true, '{"fraud_status":"accept"}')),
  'duplicate', 'The same capture twice changes nothing');
reset role;

select * from finish();
rollback;
