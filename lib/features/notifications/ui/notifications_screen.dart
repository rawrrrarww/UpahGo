import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/async_views.dart';
import '../../../l10n/app_localizations.dart';
import '../../verification/logic/verification_providers.dart';
import '../data/notifications_repository.dart';
import '../logic/notification_route.dart';
import '../logic/notifications_providers.dart';

/// Bell with the unread count, for the home app bar.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final unread = ref.watch(unreadCountProvider);
    return IconButton(
      tooltip: l10n.notifTitle,
      onPressed: () => context.push(AppRoutes.notifications),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

/// All notifications (PRD 7.8), newest first. Opening the list marks them
/// read; a tap goes to the job or chat concerned.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(notificationsRepositoryProvider).markAllRead().ignore();
    ref.read(myVerificationStatusProvider.notifier).refreshQuietly();
  }

  String _text(AppLocalizations l10n, AppNotification n) {
    final title = n.params['job_title'] as String? ?? '';
    final amount = (n.params['amount'] as num?)?.toInt();
    final money = amount == null ? '' : formatRupiah(amount);
    return switch (n.kind) {
      'application_new' => l10n.notifApplicationNew(title),
      'application_accepted' => l10n.notifApplicationAccepted(title),
      'application_rejected' => l10n.notifApplicationRejected(title),
      'chat_message' => l10n.notifChatMessage,
      'wage_offer' => l10n.notifWageOffer(money),
      'wage_offer_answered' =>
        n.params['accepted'] == true
            ? l10n.notifOfferAccepted
            : l10n.notifOfferRejected,
      'qris_ready' => l10n.notifQrisReady(title),
      'payment_paid' => l10n.notifPaymentPaid(title),
      'job_cancelled' => l10n.notifJobCancelled(title),
      'work_done' => l10n.notifWorkDone(title),
      'wage_released' => l10n.notifWageReleased(money, title),
      'wage_refunded' => l10n.notifWageRefunded(money, title),
      'review_received' => l10n.notifReviewReceived,
      'report_resolved' => l10n.notifReportResolved,
      'no_show_claimed' => l10n.notifNoShowClaimed(title),
      'reminder_complete' => l10n.notifReminder(
        title,
        (n.params['hours'] as num?)?.toInt() ?? 0,
      ),
      'invitation' => l10n.notifInvitation(title, money),
      'job_match' => l10n.notifJobMatch(title),
      'verification_approved' => l10n.notifVerificationApproved,
      'verification_rejected' => l10n.notifVerificationRejected,
      _ => l10n.notifTitle,
    };
  }

  void _open(AppNotification n) {
    final route = notificationRoute(
      kind: n.kind,
      jobId: n.jobId,
      threadId: n.params['thread_id'] as String?,
    );
    if (route != null) context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.notifTitle)),
      body: AsyncBody<List<AppNotification>>(
        value: list,
        onRetry: () => ref.invalidate(notificationsProvider),
        builder: (items) => ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          children: [
            if (items.isEmpty)
              EmptyState(
                icon: Icons.notifications_rounded,
                text: l10n.notifEmpty,
              ),
            // One card per notification; unread ones get an orange dot.
            for (final n in items)
              SoftCard(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                onTap: () => _open(n),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBubble(
                      icon: n.read
                          ? Icons.notifications_none_rounded
                          : Icons.notifications_active_rounded,
                      background: n.read
                          ? AppColors.fill
                          : AppColors.paleOrange,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _text(l10n, n),
                            style: AppTypography.body.copyWith(
                              fontWeight: n.read
                                  ? FontWeight.w400
                                  : FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formatDate(n.createdAt),
                            style: AppTypography.chatTime.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!n.read)
                      Container(
                        margin: const EdgeInsets.only(top: AppSpacing.xxs),
                        width: AppSizes.unreadDot,
                        height: AppSizes.unreadDot,
                        decoration: const BoxDecoration(
                          color: AppColors.brandOrange,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
