-- Midtrans Snap puts every method on one page (migration 20261211010000):
-- * A card capture counts as paid only when fraud screening accepted it
--   (fraud_status 'accept'); 'challenge' waits for the settlement.
-- * A denied or cancelled attempt no longer cancels the job: the employer
--   can still pick another method until the link expires (expire_overdue_
--   payments and Midtrans 'expire' still close it, BR-05).
-- * The service role reads the tables the Edge Functions query directly
--   (check-payment: jobs, payments; send-push: device_tokens). Hosted
--   projects do not grant these by default, so check-payment found no
--   payment and the "Cek pembayaran" button never confirmed one.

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
  elsif p_transaction_status = 'capture'
     and coalesce(p_payload ->> 'fraud_status', '') <> 'accept' then
    -- A card under fraud review (challenge) or denied is not paid yet; the
    -- later settlement notification decides.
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

create or replace function public.record_midtrans_status(
  p_order_id text,
  p_transaction_id text,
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
  v_outcome text;
begin
  v_outcome := private.mark_payment_paid(p_order_id, p_transaction_id,
    p_transaction_status, p_signature_valid, p_payload);
  if v_outcome = 'ignored' and p_signature_valid
     and p_transaction_status = 'expire' then
    perform private.expire_payment(p_order_id);
    v_outcome := 'expired';
  end if;
  return v_outcome;
end;
$$;
revoke execute on function public.record_midtrans_status(text, text, text, boolean, jsonb) from public, anon, authenticated;
grant execute on function public.record_midtrans_status(text, text, text, boolean, jsonb) to service_role;

grant select on public.jobs, public.payments, public.payment_events to service_role;
grant select, delete on public.device_tokens to service_role;
