-- The user hears the admin's KTP decision (owner feedback 2026-12-15):
-- a notification (and push) when a manual review is approved or rejected.

alter table public.notifications drop constraint notifications_kind_check;
alter table public.notifications
  add constraint notifications_kind_check check (kind in (
    'application_new', 'application_accepted', 'application_rejected',
    'chat_message', 'wage_offer', 'wage_offer_answered',
    'qris_ready', 'payment_paid', 'job_cancelled',
    'work_done', 'wage_released', 'wage_refunded',
    'review_received', 'report_resolved',
    'no_show_claimed', 'reminder_complete',
    'invitation', 'job_match',
    'verification_approved', 'verification_rejected'
  ));

-- Approve, or reject (BR-01: rejected users cannot use the app), then tell
-- the user.
create or replace function public.admin_decide_verification(p_user_id uuid, p_approve boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status text := case when p_approve then 'verified' else 'rejected' end;
begin
  perform private.require_admin();
  update private.identity_verifications
  set status = v_status, reviewed_by = (select auth.uid()), reviewed_at = now()
  where user_id = p_user_id and status = 'pending_review';
  if not found then
    raise exception 'not_found' using errcode = 'P0001';
  end if;
  update public.profiles set verification_status = v_status where id = p_user_id;
  insert into public.notifications (user_id, kind)
  values (p_user_id,
    case when p_approve then 'verification_approved' else 'verification_rejected' end);
end;
$$;
