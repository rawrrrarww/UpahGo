import '../../../core/router/routes.dart';

/// Where a notification leads, for a tap in the list or on a push (PRD 7.8).
/// Null when there is nothing more to open.
String? notificationRoute({
  required String kind,
  String? jobId,
  String? threadId,
}) {
  if (threadId != null) return AppRoutes.chat(threadId);
  if (kind == 'invitation') return AppRoutes.invitations;
  if (jobId == null) return null;
  if (kind == 'qris_ready') return AppRoutes.pay(jobId);
  return AppRoutes.job(jobId);
}
