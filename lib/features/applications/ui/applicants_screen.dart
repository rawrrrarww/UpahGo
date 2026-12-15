import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../../invitations/ui/invitations_screen.dart';
import '../../jobs/logic/job_feed_providers.dart';
import '../../jobs/logic/job_listing.dart';
import '../../jobs/ui/job_widgets.dart';
import '../../trust/logic/trust_models.dart';
import '../../trust/logic/trust_providers.dart';
import '../../trust/ui/trust_widgets.dart';
import '../logic/applications_providers.dart';
import '../logic/models.dart';
import 'action_messages.dart';
import 'chat_screens.dart' show RatedAvatar;
import 'cv_pdf_button.dart';

/// Whether the job is paid and the poster now manages the workers rather
/// than choosing applicants (PRD 7.5).
bool isManaging(JobListing? job) =>
    job != null && (job.status == 'in_progress' || job.status == 'completed');

/// The poster's page for one job. Before payment: every applicant, best
/// match first with the reason, or sorted by hand (F-AI-05; nobody is
/// hidden), and auto-find at the end. After payment: "Kelola pekerjaan",
/// only the workers with Pekerjaan Selesai, Pekerja tidak hadir and Beri
/// ulasan.
class ApplicantsScreen extends ConsumerStatefulWidget {
  const ApplicantsScreen({super.key, required this.jobId});

  final String jobId;

  @override
  ConsumerState<ApplicantsScreen> createState() => _ApplicantsScreenState();
}

class _ApplicantsScreenState extends ConsumerState<ApplicantsScreen> {
  ApplicantOrder _order = ApplicantOrder.recommended;

  void _refresh() {
    ref.invalidate(applicantsProvider(widget.jobId));
    ref.invalidate(jobDetailProvider(widget.jobId));
    ref.invalidate(crewProvider(widget.jobId));
    ref.invalidate(myJobsProvider);
  }

  Future<void> _respond(Applicant a, {required bool accept}) async {
    final l10n = AppLocalizations.of(context);
    final sure = await confirmAction(
      context,
      title: accept
          ? l10n.applicantAcceptTitle(a.name)
          : l10n.applicantRejectTitle(a.name),
      body: accept
          ? l10n.applicantAcceptBody(a.name, formatRupiah(a.agreedWage))
          : l10n.applicantRejectBody(a.name),
      confirm: accept ? l10n.applicantAccept : l10n.applicantReject,
      cancel: l10n.trustCancel,
      destructive: !accept,
    );
    if (!sure || !mounted) return;
    await runAction(
      context,
      () => ref
          .read(applicationsRepositoryProvider)
          .respond(a.applicationId, accept: accept),
    );
    _refresh();
  }

  Future<void> _chat(String workerId) async {
    String? threadId;
    final ok = await runAction(context, () async {
      threadId = await ref
          .read(applicationsRepositoryProvider)
          .openChat(widget.jobId, workerId: workerId);
    });
    if (ok && mounted) context.push(AppRoutes.chat(threadId!));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final job = ref.watch(jobDetailProvider(widget.jobId)).value;
    final applicants = ref.watch(applicantsProvider(widget.jobId));
    final managing = isManaging(job);

    final accepted =
        applicants.value?.where((a) => a.status == 'accepted').toList() ??
        const <Applicant>[];
    final total = accepted.fold<int>(0, (sum, a) => sum + a.agreedWage);
    final orders = [
      (ApplicantOrder.recommended, l10n.orderRecommended),
      (ApplicantOrder.nearest, l10n.orderNearest),
      (ApplicantOrder.rating, l10n.orderRating),
    ];

    return Scaffold(
      backgroundColor: AppColors.surface,
      // The job's title is the page title; its details are one tap back.
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(managing ? l10n.manageJobTitle : l10n.applicantsTitle),
            if (job != null)
              Text(
                job.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body.copyWith(color: AppColors.inkMuted),
              ),
          ],
        ),
      ),
      // PRD 7.4: slots full -> one QRIS for every worker's wage.
      bottomNavigationBar: job?.status == 'awaiting_payment'
          ? BottomActionArea(
              children: [
                FilledButton.icon(
                  onPressed: () => context.push(AppRoutes.pay(job!.id)),
                  icon: const Icon(Icons.account_balance_wallet_outlined),
                  label: Text(l10n.payTotalButton(formatRupiah(total))),
                ),
              ],
            )
          : null,
      body: AsyncBody<List<Applicant>>(
        value: applicants,
        onRetry: _refresh,
        builder: (list) => RefreshIndicator(
          onRefresh: () async => _refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.xl,
            ),
            children: [
              if (managing)
                _WorkersSection(job: job!, applicants: list, onChat: _chat)
              else ...[
                // How full the job is, at a glance.
                if (job != null)
                  SoftCard(
                    child: Row(
                      children: [
                        const IconBubble(icon: Icons.groups_rounded),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.jobSlotsFilled(
                                  accepted.length,
                                  job.workersNeeded,
                                ),
                                style: AppTypography.label,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                child: LinearProgressIndicator(
                                  value: job.workersNeeded == 0
                                      ? 0
                                      : accepted.length / job.workersNeeded,
                                  minHeight: AppSpacing.xs,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (total > 0) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            formatRupiah(total),
                            style: AppTypography.titleSmall.copyWith(
                              color: AppColors.orangeText,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                SectionTitle(
                  title: l10n.applicantsTitle,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xxs,
                    AppSpacing.lg,
                    AppSpacing.xxs,
                    AppSpacing.xxs,
                  ),
                  trailing: Text(
                    l10n.applicantsCount(list.length),
                    style: AppTypography.label.copyWith(
                      color: AppColors.inkMuted,
                    ),
                  ),
                ),
                if (list.length > 1)
                  PillTabs<ApplicantOrder>(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    selected: _order,
                    tabs: [
                      for (final (order, label) in orders)
                        PillTab(order, label),
                    ],
                    onSelected: (order) => setState(() => _order = order),
                  ),
                if (list.isEmpty)
                  EmptyState(
                    icon: Icons.group_rounded,
                    text: l10n.applicantsEmpty,
                  ),
                if (list.isNotEmpty)
                  SoftCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, a) in sortApplicants(
                          list,
                          _order,
                        ).indexed) ...[
                          if (i > 0)
                            const Divider(
                              indent:
                                  AppSpacing.md +
                                  AppSizes.chatAvatar +
                                  AppSpacing.sm,
                            ),
                          _ApplicantCard(
                            applicant: a,
                            canDecide: job?.status == 'open',
                            onAccept: () => _respond(a, accept: true),
                            onReject: () => _respond(a, accept: false),
                            onChat: () => _chat(a.workerId),
                          ),
                        ],
                      ],
                    ),
                  ),
                // F-AI-08: auto-find comes after the people who applied.
                if (job?.status == 'open') ...[
                  const SizedBox(height: AppSpacing.lg),
                  InvitationSection(jobId: widget.jobId),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One applicant in a compact row: photo with rating, name, then the wage
/// they agreed and why they fit on one muted line; CV and chat on the right.
/// Tolak / Terima sit low under it while they can still be chosen.
class _ApplicantCard extends StatelessWidget {
  const _ApplicantCard({
    required this.applicant,
    required this.canDecide,
    required this.onAccept,
    required this.onReject,
    required this.onChat,
  });

  final Applicant applicant;
  final bool canDecide;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final a = applicant;
    final deciding = canDecide && a.status == 'submitted';
    final (statusText, tone, icon) = a.needsWageReconfirm
        ? (l10n.wageWaiting, StatusTone.warning, Icons.hourglass_empty)
        : switch (a.status) {
            'accepted' => (
              l10n.appAccepted,
              StatusTone.success,
              Icons.check_circle_outline,
            ),
            'rejected' => (
              l10n.appRejected,
              StatusTone.danger,
              Icons.cancel_outlined,
            ),
            'withdrawn' => (l10n.appWithdrawn, StatusTone.danger, Icons.undo),
            _ => (l10n.appNew, StatusTone.neutral, Icons.fiber_new_outlined),
          };
    // F-AI-05: the reason in one line, strongest first.
    final reason = [
      if (a.matchedSkills.isNotEmpty) a.matchedSkills.take(2).join(', '),
      if (a.experienceMonths > 0) l10n.reasonMonths(a.experienceMonths),
      if (a.distanceKm != null) distanceText(l10n, a.distanceKm),
      if (a.jobsCompleted > 0) l10n.reasonCompleted(a.jobsCompleted),
    ].join(dotSep);
    const small = Size(0, AppSizes.inviteButton);

    // A row in the one white sheet of applicants, not a box of its own.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xxs,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // The rating on the photo; tap it for the reviews.
              InkWell(
                customBorder: const CircleBorder(),
                onTap: a.rating == null
                    ? null
                    : () => showReviewsSheet(
                        context,
                        userId: a.workerId,
                        name: a.name,
                      ),
                child: RatedAvatar(
                  url: null,
                  size: AppSizes.chatAvatar,
                  rating: a.rating,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            a.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          formatRupiah(a.agreedWage),
                          style: AppTypography.label.copyWith(
                            color: AppColors.orangeText,
                          ),
                        ),
                      ],
                    ),
                    if (reason.isNotEmpty)
                      Text(
                        reason,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body.copyWith(
                          color: AppColors.inkMuted,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.cvViewButton,
                onPressed: () => openCvView(context, a.cv),
                icon: const Icon(Icons.description_outlined),
              ),
              IconButton(
                tooltip: l10n.navChat,
                onPressed: onChat,
                icon: const Icon(Icons.chat_bubble_outline),
              ),
            ],
          ),
          if (deciding)
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.xxs,
                right: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: small,
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                        textStyle: AppTypography.label,
                        tapTargetSize: MaterialTapTargetSize.padded,
                      ),
                      onPressed: onReject,
                      child: Text(l10n.applicantReject),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: small,
                        textStyle: AppTypography.label,
                        tapTargetSize: MaterialTapTargetSize.padded,
                      ),
                      onPressed: a.needsWageReconfirm ? null : onAccept,
                      child: Text(l10n.applicantAccept),
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Align(
                alignment: Alignment.centerLeft,
                child: StatusPill(text: statusText, icon: icon, tone: tone),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Kelola pekerjaan": each paid worker with their status and the actions
/// that fit it (PRD 7.5, 7.6, BR-11). Nothing about applicants or
/// auto-find any more.
class _WorkersSection extends ConsumerWidget {
  const _WorkersSection({
    required this.job,
    required this.applicants,
    required this.onChat,
  });

  final JobListing job;
  final List<Applicant> applicants;
  final void Function(String workerId) onChat;

  Future<void> _complete(
    BuildContext context,
    WidgetRef ref, {
    String? applicationId,
  }) async {
    final l10n = AppLocalizations.of(context);
    final sure = await confirmAction(
      context,
      title: l10n.completeConfirmTitle,
      body: l10n.completeConfirmBody,
      confirm: l10n.completeButton,
      cancel: l10n.trustCancel,
    );
    if (!sure || !context.mounted) return;
    await runAction(
      context,
      () => ref
          .read(trustRepositoryProvider)
          .completeWork(job.id, applicationId: applicationId),
    );
    ref.invalidate(crewProvider(job.id));
    ref.invalidate(jobDetailProvider(job.id));
    ref.invalidate(myJobsProvider);
  }

  Future<void> _claimNoShow(
    BuildContext context,
    WidgetRef ref,
    CrewMember member,
  ) async {
    final l10n = AppLocalizations.of(context);
    final sure = await confirmAction(
      context,
      title: l10n.noShowConfirmTitle(member.name),
      body: l10n.noShowConfirmBody,
      confirm: l10n.noShowButton,
      cancel: l10n.trustCancel,
      destructive: true,
    );
    if (!sure || !context.mounted) return;
    await runAction(
      context,
      () => ref.read(trustRepositoryProvider).claimNoShow(member.applicationId),
    );
    ref.invalidate(crewProvider(job.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final crew = ref.watch(crewProvider(job.id));
    final wages = {for (final a in applicants) a.applicationId: a};
    // BR-11: nobody can be "absent" before the work starts.
    final started = !job.startAt.isAfter(DateTime.now());

    return AsyncBody<List<CrewMember>>(
      value: crew,
      onRetry: () => ref.invalidate(crewProvider(job.id)),
      builder: (members) {
        final open = members.where((m) => m.canComplete).length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The wage is paid in and held: one green line says so.
            SoftCard(
              child: Row(
                children: [
                  const IconBubble(
                    icon: Icons.verified_user_rounded,
                    background: AppColors.successContainer,
                    foreground: AppColors.success,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.manageWageSafe,
                      style: AppTypography.label.copyWith(
                        color: AppColors.onSuccessContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SectionTitle(
              title: l10n.crewTitle,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxs,
                AppSpacing.lg,
                AppSpacing.xxs,
                AppSpacing.sm,
              ),
              trailing: Text(
                l10n.applicantsCount(members.length),
                style: AppTypography.label.copyWith(color: AppColors.inkMuted),
              ),
            ),
            SoftCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (i, m) in members.indexed) ...[
                    if (i > 0)
                      const Divider(
                        indent: AppSpacing.md + AppSizes.chatAvatar,
                      ),
                    _WorkerCard(
                      member: m,
                      applicant: wages[m.applicationId],
                      canClaim: started,
                      onComplete: () => _complete(
                        context,
                        ref,
                        applicationId: m.applicationId,
                      ),
                      onNoShow: () => _claimNoShow(context, ref, m),
                      onChat: () => onChat(m.workerId),
                      onReview: () async {
                        final ok = await showReviewDialog(
                          context,
                          ref,
                          jobId: job.id,
                          revieweeId: m.workerId,
                          name: m.name,
                        );
                        if (ok) ref.invalidate(crewProvider(job.id));
                      },
                    ),
                  ],
                ],
              ),
            ),
            if (open > 1) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: () => _complete(context, ref),
                icon: const Icon(Icons.done_all),
                label: Text(l10n.completeAllButton),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _WorkerCard extends StatelessWidget {
  const _WorkerCard({
    required this.member,
    required this.applicant,
    required this.canClaim,
    required this.onComplete,
    required this.onNoShow,
    required this.onChat,
    required this.onReview,
  });

  final CrewMember member;
  final Applicant? applicant;
  final bool canClaim;
  final VoidCallback onComplete;
  final VoidCallback onNoShow;
  final VoidCallback onChat;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final m = member;
    final (color, icon) = switch (m.workStatus) {
      'released' => (AppColors.success, Icons.check_circle_outline),
      'refunded' => (AppColors.danger, Icons.undo),
      'no_show_claimed' => (AppColors.warning, Icons.report_outlined),
      _ => (AppColors.orangeText, Icons.engineering_outlined),
    };
    const small = Size(0, AppSizes.inviteButton);
    final compact = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(small),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
      textStyle: const WidgetStatePropertyAll(AppTypography.label),
    );

    // A row in the crew sheet: who, their wage and where they stand, then
    // only the actions that fit now.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xxs,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              RatedAvatar(
                url: null,
                size: AppSizes.chatAvatar,
                rating: applicant?.rating,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            m.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall,
                          ),
                        ),
                        if (applicant != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            formatRupiah(applicant!.agreedWage),
                            style: AppTypography.label.copyWith(
                              color: AppColors.orangeText,
                            ),
                          ),
                        ],
                      ],
                    ),
                    Row(
                      children: [
                        Icon(icon, size: AppSizes.tagIcon, color: color),
                        const SizedBox(width: AppSpacing.xxs),
                        Flexible(
                          child: Text(
                            m.reviewed
                                ? '${workStatusText(l10n, m.workStatus)}$dotSep${l10n.reviewDone}'
                                : workStatusText(l10n, m.workStatus),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.label.copyWith(
                              color: color,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.navChat,
                onPressed: onChat,
                icon: const Icon(Icons.chat_bubble_outline),
              ),
            ],
          ),
          if (m.canComplete || m.canReview)
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.xs,
                left: AppSizes.chatAvatar + AppSpacing.sm,
                right: AppSpacing.sm,
              ),
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xxs,
                children: [
                  if (m.canComplete)
                    FilledButton.icon(
                      style: compact,
                      onPressed: onComplete,
                      icon: const Icon(Icons.check, size: AppSizes.factIcon),
                      label: Text(l10n.completeButton),
                    ),
                  if (m.canComplete && canClaim)
                    TextButton(
                      style: compact.copyWith(
                        foregroundColor: const WidgetStatePropertyAll(
                          AppColors.danger,
                        ),
                      ),
                      onPressed: onNoShow,
                      child: Text(l10n.noShowButton),
                    ),
                  if (m.canReview)
                    OutlinedButton.icon(
                      style: compact,
                      onPressed: onReview,
                      icon: const Icon(
                        Icons.star_outline_rounded,
                        size: AppSizes.factIcon,
                      ),
                      label: Text(l10n.reviewButton),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
