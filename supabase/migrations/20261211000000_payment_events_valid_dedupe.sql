-- A notification with a bad signature must not block the real one.
-- Before: payment_events_once was unique on (transaction_id, status) for
-- every row, so an unverified "settlement" took the slot and the verified
-- settlement (webhook retry or check-payment) came back as 'duplicate',
-- leaving a paid QRIS stuck at pending. Now only verified notifications are
-- deduplicated; unverified ones are still stored for the audit trail.

alter table public.payment_events drop constraint payment_events_once;

create unique index payment_events_once_valid
  on public.payment_events (midtrans_transaction_id, transaction_status)
  where signature_valid;

create or replace function private.mark_payment_paid(
  p_midtrans_order_id text,
  p_midtrans_transaction_id text,
  p_transaction_status text,
  p_signature_valid boolean,
  p_payload jsonb
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_event_id uuid;
  v_payment public.payments%rowtype;
  v_outcome text;
begin
  select * into v_payment
  from public.payments
  where midtrans_order_id = p_midtrans_order_id
  for update;

  insert into public.payment_events (
    payment_id, midtrans_order_id, midtrans_transaction_id,
    transaction_status, signature_valid, payload
  )
  values (
    v_payment.id, p_midtrans_order_id, p_midtrans_transaction_id,
    p_transaction_status, p_signature_valid, p_payload
  )
  on conflict (midtrans_transaction_id, transaction_status)
    where signature_valid
    do nothing
  returning id into v_event_id;

  if v_event_id is null then
    return 'duplicate';
  end if;

  if not p_signature_valid then
    v_outcome := 'invalid_signature';
  elsif v_payment.id is null then
    v_outcome := 'unknown_order';
  elsif p_transaction_status not in ('settlement', 'capture') then
    v_outcome := 'ignored';
  elsif v_payment.status = 'paid' then
    v_outcome := 'duplicate';
  elsif v_payment.status <> 'pending' then
    -- Money arrived for an expired/cancelled QRIS: an admin must look.
    v_outcome := 'needs_review';
  else
    update public.payments
    set status = 'paid', paid_at = now()
    where id = v_payment.id;

    update public.jobs
    set status = 'in_progress'
    where id = v_payment.job_id and status = 'awaiting_payment';

    update public.applications
    set work_status = 'working'
    where job_id = v_payment.job_id
      and status = 'accepted'
      and work_status = 'not_started';

    v_outcome := 'paid';
  end if;

  update public.payment_events set outcome = v_outcome where id = v_event_id;
  return v_outcome;
end;
$$;
revoke execute on function private.mark_payment_paid(text, text, text, boolean, jsonb) from public, anon, authenticated;
grant execute on function private.mark_payment_paid(text, text, text, boolean, jsonb) to service_role;
