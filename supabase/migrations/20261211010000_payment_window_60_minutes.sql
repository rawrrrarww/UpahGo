-- Payment window 10 -> 60 minutes for every method (Midtrans Snap: QRIS,
-- e-wallet, bank transfer, card, minimarket). Bank transfer and minimarket
-- need time to reach an ATM or a shop. Still one link per job, never
-- re-issued; expiry still cancels the job (BR-05, private.expire_payment).

create or replace function public.prepare_payment(p_user_id uuid, p_job_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_job public.jobs%rowtype;
  v_payment public.payments%rowtype;
  v_amount bigint;
begin
  select * into v_job from public.jobs where id = p_job_id for update;
  if not found or v_job.poster_id <> p_user_id then
    raise exception 'not_found' using errcode = 'P0001';
  end if;

  select * into v_payment from public.payments
  where job_id = p_job_id and status in ('pending', 'paid');
  if found then
    return jsonb_build_object('payment_id', v_payment.id, 'order_id', v_payment.midtrans_order_id,
      'amount', v_payment.total_amount, 'status', v_payment.status,
      'qr_url', v_payment.qris_string, 'expires_at', v_payment.expires_at, 'existing', true);
  end if;

  if v_job.status <> 'awaiting_payment' then
    raise exception 'not_awaiting_payment' using errcode = 'P0001';
  end if;

  select coalesce(sum(agreed_wage), 0) into v_amount from public.applications
  where job_id = p_job_id and status = 'accepted' and not needs_wage_reconfirm;
  if v_amount <= 0 then
    raise exception 'not_awaiting_payment' using errcode = 'P0001';
  end if;

  insert into public.payments (job_id, total_amount, midtrans_order_id, expires_at)
  values (p_job_id, v_amount,
    'UPG-' || replace(gen_random_uuid()::text, '-', ''),
    now() + interval '60 minutes')
  returning * into v_payment;

  return jsonb_build_object('payment_id', v_payment.id, 'order_id', v_payment.midtrans_order_id,
    'amount', v_payment.total_amount, 'status', v_payment.status,
    'qr_url', null, 'expires_at', v_payment.expires_at, 'existing', false);
end;
$$;
revoke execute on function public.prepare_payment(uuid, uuid) from public, anon, authenticated;
grant execute on function public.prepare_payment(uuid, uuid) to service_role;

comment on column public.payments.qris_string is
  'Midtrans Snap redirect_url (payment link); name kept from the QRIS-only version.';
