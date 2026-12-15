import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../data/applications_repository.dart';

/// [notAllowed] replaces the generic not_allowed text where the action
/// knows the reason (e.g. a worker opening chat on a closed job).
String actionError(AppLocalizations l10n, Object error, {String? notAllowed}) =>
    switch (error is ActionException ? error.code : null) {
      'not_verified' => l10n.errNotVerified,
      'job_closed' => l10n.errJobClosed,
      'already_applied' => l10n.errAlreadyApplied,
      'wage_not_confirmed' => l10n.errWageNotConfirmed,
      'slots_full' => l10n.errSlotsFull,
      'already_reviewed' => l10n.errAlreadyReviewed,
      'payment_not_paid' => l10n.errPaymentNotPaid,
      'not_in_progress' || 'not_releasable' => l10n.errNotReleasable,
      'not_claimable' => l10n.errNotClaimable,
      'apply_restricted' => l10n.errApplyRestricted,
      'not_admin' => l10n.errNotAdmin,
      'not_awaiting_payment' => l10n.errNotAwaitingPayment,
      'rebuttal_closed' => l10n.errRebuttalClosed,
      'not_cancellable' => l10n.errNotCancellable,
      'not_allowed' => notAllowed ?? l10n.errNotAllowed,
      // The server answered, so the connection is fine.
      String() => l10n.errServerRefused,
      null => l10n.postFailed,
    };

/// Runs an action and shows a snackbar if the server refuses it.
Future<bool> runAction(
  BuildContext context,
  Future<void> Function() action, {
  String? notAllowed,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  try {
    await action();
    return true;
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text(actionError(l10n, e, notAllowed: notAllowed))),
    );
    return false;
  }
}

String applicationStatusText(AppLocalizations l10n, String status) =>
    switch (status) {
      'submitted' => l10n.appSubmitted,
      'accepted' => l10n.appAccepted,
      'rejected' => l10n.appRejected,
      _ => l10n.appWithdrawn,
    };

String jobStatusText(AppLocalizations l10n, String status, String moderation) {
  if (status == 'open' && moderation == 'pending_review') {
    return l10n.postHeldTitle;
  }
  return switch (status) {
    'open' => l10n.jobStatusOpen,
    'awaiting_payment' => l10n.jobStatusAwaiting,
    'in_progress' => l10n.jobStatusInProgress,
    'completed' => l10n.jobStatusCompleted,
    'cancelled' => l10n.jobStatusCancelled,
    'expired' => l10n.jobStatusExpired,
    _ => l10n.jobStatusDraft,
  };
}
