import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../jobs/logic/job_edit_providers.dart';
import '../../jobs/logic/job_feed_providers.dart';
import '../../jobs/logic/job_listing.dart';
import '../../trust/ui/trust_widgets.dart';
import '../logic/applications_providers.dart';
import 'action_messages.dart';
import 'work_screen.dart' show workStageLabel;

/// Bottom actions of the job detail: Lamar + Chat for workers, the applicant
/// list for the poster.
class JobActions extends ConsumerWidget {
  const JobActions({super.key, required this.job});

  final JobListing job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final repository = ref.watch(applicationsRepositoryProvider);

    if (job.posterId == repository.userId) {
      return BottomActionArea(
        children: [
          // PRD 7.4: slots full -> one QRIS for every worker's wage.
          if (job.status == 'awaiting_payment') ...[
            InlineMessage.info(text: l10n.payNeeded),
            FilledButton.icon(
              onPressed: () => context.push(AppRoutes.pay(job.id)),
              icon: const Icon(Icons.qr_code_2),
              label: Text(l10n.payButton),
            ),
          ],
          FilledButton(
            onPressed: () => context.push(AppRoutes.applicants(job.id)),
            child: Text(
              job.status == 'in_progress' || job.status == 'completed'
                  ? l10n.manageJobButton
                  : l10n.viewApplicants,
            ),
          ),
          // PRD 7.2: editable until the job waits for payment.
          if (job.status == 'open')
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.editJob(job.id)),
              icon: const Icon(Icons.edit_outlined),
              label: Text(l10n.editTitle),
            ),
          // BR-07: a paid job cannot be cancelled.
          if (job.status == 'open' || job.status == 'awaiting_payment')
            TextButton(
              onPressed: () async {
                final sure = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(l10n.cancelJobConfirmTitle),
                    content: Text(l10n.cancelJobConfirmBody),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(l10n.trustCancel),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(l10n.cancelJobButton),
                      ),
                    ],
                  ),
                );
                if (sure != true || !context.mounted) return;
                await runAction(
                  context,
                  () => ref.read(jobEditRepositoryProvider).cancel(job.id),
                );
                ref.invalidate(jobDetailProvider(job.id));
                ref.invalidate(myJobsProvider);
              },
              child: Text(l10n.cancelJobButton),
            ),
        ],
      );
    }

    final application = ref.watch(myApplicationForProvider(job.id)).value;
    void refresh() {
      ref.invalidate(myApplicationForProvider(job.id));
      ref.invalidate(myApplicationsProvider);
    }

    Future<void> chat() async {
      String? threadId;
      final ok = await runAction(context, () async {
        threadId = await repository.openChat(job.id);
      }, notAllowed: l10n.errChatNotOpen);
      if (ok && context.mounted) context.push(AppRoutes.chat(threadId!));
    }

    final active =
        application != null &&
        (application.status == 'submitted' || application.status == 'accepted');

    return BottomActionArea(
      children: [
        // The same stage as the Kerjaku card: it follows the employer.
        if (application != null)
          Builder(
            builder: (context) {
              final (text, tone, icon) = workStageLabel(l10n, application);
              return Align(
                alignment: Alignment.centerLeft,
                child: StatusPill(text: text, icon: icon, tone: tone),
              );
            },
          ),
        // PRD 7.4: the wage is paid in and held.
        if (application?.status == 'accepted' &&
            application?.workStatus == 'working') ...[
          InlineMessage.info(text: l10n.payWageSafe),
        ],
        if (application != null && application.needsWageReconfirm) ...[
          InlineMessage.warning(
            text: l10n.wageChanged(formatRupiah(job.wagePerWorker)),
          ),
          FilledButton(
            onPressed: () async {
              await runAction(
                context,
                () => repository.confirmWage(application.id, agree: true),
              );
              refresh();
            },
            child: Text(l10n.wageAgree),
          ),
          TextButton(
            onPressed: () async {
              await runAction(
                context,
                () => repository.confirmWage(application.id, agree: false),
              );
              refresh();
            },
            child: Text(l10n.wageDecline),
          ),
        ] else if (!active && job.status == 'open' && job.slotsLeft > 0)
          // Chat and Lamar side by side; Lamar is the wider, main one.
          Row(
            children: [
              SizedBox(
                width: AppSizes.buttonHeight,
                height: AppSizes.buttonHeight,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: chat,
                  child: Icon(
                    Icons.chat_bubble_outline,
                    semanticLabel: l10n.navChat,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: FilledButton(
                  onPressed: () => context.push(AppRoutes.apply(job.id)),
                  child: Text(l10n.applyButton),
                ),
              ),
            ],
          )
        else ...[
          OutlinedButton.icon(
            onPressed: chat,
            icon: const Icon(Icons.chat_bubble_outline),
            label: Text(l10n.navChat),
          ),
        ],
        // BR-11: the employer says I did not come; I can answer.
        if (application != null &&
            application.workStatus == 'no_show_claimed') ...[
          NoShowPanel(applicationId: application.id),
        ],
        // PRD 7.6: review the employer once the wage was released.
        if (application != null && application.workStatus == 'released') ...[
          EmployerReviewButton(
            jobId: job.id,
            posterId: job.posterId,
            posterName: job.posterName,
          ),
        ],
        if (active && job.status != 'in_progress' && job.status != 'completed')
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () async {
              // Asked first: a slip of the thumb must not cancel the work.
              final sure = await confirmAction(
                context,
                title: l10n.withdrawConfirmTitle,
                body: l10n.withdrawConfirmBody(job.title),
                confirm: l10n.applyWithdraw,
                cancel: l10n.withdrawKeep,
                destructive: true,
              );
              if (!sure || !context.mounted) return;
              await runAction(
                context,
                () => repository.withdraw(application.id),
              );
              refresh();
            },
            child: Text(l10n.applyWithdraw),
          ),
      ],
    );
  }
}
