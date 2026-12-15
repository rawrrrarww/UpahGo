-- Money: webhook idempotency, held wage release/refund, payouts, ledger.
-- BR-04, BR-07, BR-09, BR-11, BR-12. Users: B = employer, W1/W2 = workers,
-- U = unverified user.
begin;
create extension if not exists pgtap with schema extensions;
select plan(27);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-00000000000b', 'b@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000d1', 'w1@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000d2', 'w2@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000d3', 'u@test.local', 'authenticated', 'authenticated');

select private.record_identity_verification('00000000-0000-0000-0000-00000000000b', 'h-b', 'BUDI SANTOSO', '1985-05-05', null, null, false);
select private.record_identity_verification('00000000-0000-0000-0000-0000000000d1', 'h-w1', 'SITI AMINAH', '1990-01-01', null, null, false);
select private.record_identity_verification('00000000-0000-0000-0000-0000000000d2', 'h-w2', 'RINA WATI', '1995-02-02', null, null, false);

-- A green job for 2 workers at Rp 100.000, both accepted, waiting for QRIS.
insert into public.jobs (id, poster_id, title, category_slug, district_name, workers_needed,
  job_type, start_at, end_at, working_hours, wage_per_worker)
values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-00000000000b',
  'Bersih sungai', 'environment_cleanup', 'Coblong', 2, 'daily',
  now() + interval '1 day', now() + interval '1 day 4 hours', '07.00-11.00', 100000);
update public.jobs set status = 'awaiting_payment', moderation_status = 'approved'
  where id = '00000000-0000-0000-0000-0000000000f1';
insert into public.applications (id, job_id, worker_id, agreed_wage, status) values
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000d1', 100000, 'accepted'),
  ('00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000d2', 100000, 'accepted');
insert into public.payments (job_id, total_amount, midtrans_order_id, expires_at) values
  ('00000000-0000-0000-0000-0000000000f1', 200000, 'order-f1', now() + interval '10 minutes');

-- --------------------------------------------------------------- webhook
select is(private.mark_payment_paid('order-f1', 'tx-1', 'pending', true, '{}'), 'ignored',
  'A pending notification does not mark the job paid');
select is(private.mark_payment_paid('order-f1', 'tx-1', 'settlement', false, '{}'), 'invalid_signature',
  'A bad signature is recorded but ignored');
select is((select status from public.payments where midtrans_order_id = 'order-f1'), 'pending',
  'Payment is still pending after a bad signature');
select is(private.mark_payment_paid('order-f1', 'tx-1', 'settlement', true, '{}'), 'paid',
  'A valid settlement after a bad-signature one for the same transaction still marks it paid');
select is((select status from public.jobs where id = '00000000-0000-0000-0000-0000000000f1'), 'in_progress',
  'Paid job moves to in_progress');
select is((select count(*)::int from public.applications where job_id = '00000000-0000-0000-0000-0000000000f1' and work_status = 'working'),
  2, 'Both accepted workers are now working');
select is(private.mark_payment_paid('order-f1', 'tx-1', 'settlement', true, '{}'), 'duplicate',
  'The same notification twice changes nothing');
select is(private.mark_payment_paid('order-unknown', 'tx-9', 'settlement', true, '{}'), 'unknown_order',
  'An unknown order is recorded but ignored');
select is((select count(*)::int from public.payment_events where midtrans_order_id in ('order-f1', 'order-unknown')), 4, 'Every distinct notification is stored once');

-- --------------------------------------------------------------- release
select is(private.release_wage('00000000-0000-0000-0000-0000000000a1', 'employer_confirmed'), 'released',
  'Pekerjaan Selesai releases W1''s wage');
select is((select balance from public.wallets where user_id = '00000000-0000-0000-0000-0000000000d1'), 100000::bigint,
  'W1 wallet is credited Rp 100.000');
select is(private.release_wage('00000000-0000-0000-0000-0000000000a1', 'auto_48h'), 'already_released',
  'A second release (e.g. the 48h job racing the button) is a no-op');
select is((select balance from public.wallets where user_id = '00000000-0000-0000-0000-0000000000d1'), 100000::bigint,
  'W1 is not paid twice');
select throws_ok($$ select private.refund_wage('00000000-0000-0000-0000-0000000000a1', 'admin_decision') $$,
  'P0001', 'already_released', 'A released wage cannot be refunded');
select is((select green_jobs_completed from public.profiles where id = '00000000-0000-0000-0000-0000000000d1'), 1,
  'A green job counts toward Kontributor Hijau');

-- --------------------------------------------------- no-show claim (BR-11)
update public.applications set work_status = 'no_show_claimed' where id = '00000000-0000-0000-0000-0000000000a2';
select throws_ok($$ select private.release_wage('00000000-0000-0000-0000-0000000000a2', 'auto_48h') $$,
  'P0001', 'claim_pending', 'An open no-show claim blocks the 48h auto-release');
select is(private.refund_wage('00000000-0000-0000-0000-0000000000a2', 'no_show_no_rebuttal'), 'refunded',
  'Without a rebuttal the held wage returns to the employer');
select is((select balance from public.wallets where user_id = '00000000-0000-0000-0000-00000000000b'), 100000::bigint,
  'Employer wallet receives Rp 100.000');
select is(private.refund_wage('00000000-0000-0000-0000-0000000000a2', 'no_show_no_rebuttal'), 'already_refunded',
  'A second refund is a no-op');
select is((select status from public.jobs where id = '00000000-0000-0000-0000-0000000000f1'), 'completed',
  'The job completes once every slot is settled');

-- ---------------------------------------------------------------- payouts
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000d1","role":"authenticated"}', true);
set local role authenticated;

select isnt(public.request_payout(60000, 'ewallet', 'Siti  Aminah', '****1234'), null,
  'W1 withdraws Rp 60.000 to an account in their KTP name');
select is((select balance from public.wallets), 40000::bigint, 'W1 balance drops to Rp 40.000');
select throws_ok($$ select public.request_payout(50000, 'bank', 'SITI AMINAH', '****1234') $$,
  'P0001', 'insufficient_balance', 'Cannot withdraw more than the balance');
select throws_ok($$ select public.request_payout(40000, 'bank', 'SITI AMINAH', '****1234') $$,
  'P0001', 'below_minimum', 'Minimum withdrawal is Rp 50.000');
select throws_ok($$ select private.release_wage('00000000-0000-0000-0000-0000000000a1', 'employer_confirmed') $$,
  '42501', null, 'The app cannot call money functions directly');

reset role;

select throws_ok($$ select private.request_payout('00000000-0000-0000-0000-0000000000d2', 50000, 'bank', 'ORANG LAIN', '****9999') $$,
  'P0001', 'name_mismatch', 'Payout account name must match the KTP (BR-12)');

-- Ledger invariant: every wallet balance equals the sum of its entries.
select is(
  (select count(*)::int from public.wallets w
   where w.balance <> coalesce((select sum(l.amount) from public.wallet_ledger l where l.wallet_user_id = w.user_id), 0)),
  0, 'Every wallet balance equals the sum of its ledger');

select * from finish();
rollback;
