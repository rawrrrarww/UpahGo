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
import '../../invitations/logic/invitations_providers.dart';
import '../../jobs/logic/job_categories.dart';
import '../../jobs/ui/job_widgets.dart';
import '../logic/applications_providers.dart';
import '../logic/models.dart';
import 'action_messages.dart';

/// "Kerjaku": an orange header with the Lamaranku / Lowonganku switch and
/// the invitations envelope, status pills with counts, then one card per
/// job. `/work?tab=applied|posted` opens a given part; `tab=invites` (old
/// notification links) opens the invitations page.
class WorkScreen extends ConsumerStatefulWidget {
  const WorkScreen({super.key});

  static const tabs = ['applied', 'posted'];

  @override
  ConsumerState<WorkScreen> createState() => _WorkScreenState();
}

class _WorkScreenState extends ConsumerState<WorkScreen> {
  int _tab = 0;
  String? _asked;
  ApplicationFilter _applied = ApplicationFilter.all;
  PostedFilter _posted = PostedFilter.all;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Follow ?tab= each time it changes (the tab stays alive in the shell).
    final asked = GoRouterState.of(context).uri.queryParameters['tab'];
    if (asked == _asked) return;
    _asked = asked;
    if (asked == 'invites') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.push(AppRoutes.invitations);
      });
      return;
    }
    final index = WorkScreen.tabs.indexOf(asked ?? '');
    if (index >= 0) _tab = index;
  }

  Widget _list<T>({
    required AsyncValue<List<T>> value,
    required VoidCallback reload,
    required IconData emptyIcon,
    required String empty,
    required String emptyFiltered,
    required Widget Function(List<T>) filters,
    required bool Function(T) shown,
    required Widget Function(T) card,
  }) => RefreshIndicator(
    onRefresh: () async => reload(),
    child: AsyncBody<List<T>>(
      value: value,
      onRetry: reload,
      builder: (items) {
        final visible = items.where(shown).toList();
        return ListView(
          padding: const EdgeInsets.only(
            top: AppSpacing.xs,
            bottom: AppSpacing.xxl * 2,
          ),
          children: [
            if (items.isNotEmpty) filters(items),
            const SizedBox(height: AppSpacing.xs),
            if (items.isEmpty)
              EmptyState(icon: emptyIcon, text: empty)
            else if (visible.isEmpty)
              EmptyState(
                icon: Icons.filter_alt_off_rounded,
                text: emptyFiltered,
              )
            else
              for (final item in visible) card(item),
          ],
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final postedNew =
        ref.watch(myJobsProvider).value?.any((j) => j.hasNewApplicants) ??
        false;
    final posted = _tab == WorkScreen.tabs.indexOf('posted');
    return Scaffold(
      // Same shortcut as on Beranda, to post a job from my postings.
      floatingActionButton: posted
          ? FloatingActionButton.extended(
              // Beranda's button stays alive in the shell too.
              heroTag: 'workPostFab',
              onPressed: () => context.push(AppRoutes.postJob),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.postFab),
            )
          : null,
      body: Column(
        children: [
          GradientHeader(
            title: l10n.navWork,
            actions: const [
              _InvitesButton(),
              SizedBox(width: AppSpacing.xs),
            ],
            bottom: _Segmented(
              selected: _tab,
              labels: [l10n.workApplied, l10n.workPosted],
              dots: [false, postedNew],
              dotLabel: l10n.workNewApplicantsDot,
              onSelected: (i) => setState(() => _tab = i),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                _list<MyApplication>(
                  value: ref.watch(myApplicationsProvider),
                  reload: () => ref.invalidate(myApplicationsProvider),
                  emptyIcon: Icons.send_rounded,
                  empty: l10n.workNoApplications,
                  emptyFiltered: l10n.workFilterEmpty,
                  filters: (items) => PillTabs<ApplicationFilter>(
                    selected: _applied,
                    tabs: [
                      for (final (f, label) in [
                        (ApplicationFilter.all, l10n.filterAll),
                        (ApplicationFilter.inProcess, l10n.filterInProcess),
                        (ApplicationFilter.running, l10n.filterRunning),
                        (ApplicationFilter.done, l10n.filterDone),
                        (ApplicationFilter.closed, l10n.filterClosed),
                      ])
                        PillTab(
                          f,
                          label,
                          count: items
                              .where((a) => applicationMatches(a, f))
                              .length,
                        ),
                    ],
                    onSelected: (f) => setState(() => _applied = f),
                  ),
                  shown: (a) => applicationMatches(a, _applied),
                  card: (a) {
                    final (text, tone, icon) = workStageLabel(l10n, a);
                    return _WorkCard(
                      title: a.jobTitle,
                      photoPath: a.photoPath,
                      category: a.category,
                      wage: formatRupiah(a.agreedWage),
                      meta: a.startAt == null ? null : formatDate(a.startAt!),
                      status: _badge(text, icon, tone),
                      onTap: () => context.push(AppRoutes.job(a.jobId)),
                    );
                  },
                ),
                // The detail holds "Lihat pelamar" / "Kelola pekerjaan".
                _list<MyJob>(
                  value: ref.watch(myJobsProvider),
                  reload: () => ref.invalidate(myJobsProvider),
                  emptyIcon: Icons.campaign_rounded,
                  empty: l10n.workNoJobs,
                  emptyFiltered: l10n.workFilterEmpty,
                  filters: (items) => PillTabs<PostedFilter>(
                    selected: _posted,
                    tabs: [
                      for (final (f, label) in [
                        (PostedFilter.all, l10n.filterAll),
                        (PostedFilter.open, l10n.jobStatusOpen),
                        (
                          PostedFilter.awaitingPayment,
                          l10n.filterAwaitingPayment,
                        ),
                        (PostedFilter.running, l10n.filterRunning),
                        (PostedFilter.done, l10n.filterDone),
                        (PostedFilter.closed, l10n.filterClosed),
                      ])
                        PillTab(
                          f,
                          label,
                          count: items.where((j) => postedMatches(j, f)).length,
                        ),
                    ],
                    onSelected: (f) => setState(() => _posted = f),
                  ),
                  shown: (j) => postedMatches(j, _posted),
                  card: (j) {
                    final (tone, icon) = jobStatusTone(j.status);
                    return _WorkCard(
                      title: j.title,
                      photoPath: j.photoPath,
                      category: j.category,
                      wage: formatRupiah(j.wagePerWorker),
                      meta: l10n.workersNeeded(j.workersNeeded),
                      status: j.hasNewApplicants
                          ? _NewApplicantsTag(count: j.newApplicants)
                          : _badge(
                              jobStatusText(l10n, j.status, j.moderationStatus),
                              icon,
                              tone,
                            ),
                      // Someone applied: straight to the applicants.
                      onTap: () => context.push(
                        j.hasNewApplicants
                            ? AppRoutes.applicants(j.id)
                            : AppRoutes.job(j.id),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A status as a tinted pill: icon and word in its colour.
Widget _badge(String text, IconData icon, StatusTone tone) {
  final (fg, bg) = switch (tone) {
    StatusTone.success => (
      AppColors.onSuccessContainer,
      AppColors.successContainer,
    ),
    StatusTone.danger => (
      AppColors.onDangerContainer,
      AppColors.dangerContainer,
    ),
    StatusTone.warning => (
      AppColors.onWarningContainer,
      AppColors.warningContainer,
    ),
    StatusTone.neutral => (AppColors.orangeText, AppColors.paleOrange),
  };
  return TintBadge(text: text, icon: icon, color: fg, background: bg);
}

/// Two-part switch on the orange header: a see-through track, the chosen
/// part a white tab with orange text.
class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.selected,
    required this.labels,
    required this.dots,
    required this.dotLabel,
    required this.onSelected,
  });

  final int selected;
  final List<String> labels;
  final List<bool> dots;
  final String dotLabel;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.xxs),
    decoration: BoxDecoration(
      color: AppColors.white.withValues(alpha: 0.22),
      borderRadius: BorderRadius.circular(AppRadius.button),
    ),
    child: Row(
      children: [
        for (final (i, label) in labels.indexed)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == selected,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  height: AppSizes.segmentHeight,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? AppColors.white : null,
                    borderRadius: BorderRadius.circular(AppRadius.md - 2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.label.copyWith(
                            fontSize: 15,
                            color: i == selected
                                ? AppColors.orangeText
                                : AppColors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (dots[i]) ...[
                        const SizedBox(width: AppSpacing.xxs + 2),
                        Semantics(
                          label: dotLabel,
                          child: NewDot(
                            color: i == selected
                                ? AppColors.brandOrange
                                : AppColors.white,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// One job in Kerjaku as a card: photo, title, wage, one fact, and where it
/// stands.
class _WorkCard extends StatelessWidget {
  const _WorkCard({
    required this.title,
    required this.photoPath,
    required this.category,
    required this.wage,
    required this.meta,
    required this.status,
    required this.onTap,
  });

  final String title;
  final String? photoPath;
  final JobCategory? category;
  final String wage;
  final String? meta;
  final Widget status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SoftCard(
    margin: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.xs,
      AppSpacing.md,
      AppSpacing.xs,
    ),
    padding: const EdgeInsets.all(AppSpacing.sm),
    onTap: onTap,
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: SizedBox.square(
            dimension: AppSizes.rowThumb + AppSpacing.sm,
            child: JobPhoto(
              path: photoPath,
              category: category,
              aspectRatio: 1,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text.rich(
                TextSpan(
                  text: wage,
                  style: AppTypography.label.copyWith(
                    color: AppColors.orangeText,
                    fontWeight: FontWeight.w800,
                  ),
                  children: [
                    if (meta != null)
                      TextSpan(
                        text: '$dotSep$meta',
                        style: AppTypography.body.copyWith(
                          color: AppColors.inkMuted,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.xs),
              status,
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: AppColors.softOrange),
      ],
    ),
  );
}

/// The envelope right of "Kerjaku": opens the invitations, with how many
/// still wait for my answer.
class _InvitesButton extends ConsumerWidget {
  const _InvitesButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final waiting =
        ref.watch(myInvitationsProvider).value?.where((i) => i.open).length ??
        0;
    return IconButton(
      tooltip: waiting == 0
          ? l10n.workInvites
          : l10n.workInvitesWaiting(waiting),
      onPressed: () => context.push(AppRoutes.invitations),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.white.withValues(alpha: 0.22),
      ),
      icon: Badge(
        isLabelVisible: waiting > 0,
        backgroundColor: AppColors.white,
        textColor: AppColors.orangeText,
        label: Text('$waiting'),
        child: const Icon(Icons.mail_rounded, color: AppColors.white),
      ),
    );
  }
}

/// Orange dot with "2 pelamar baru" on a posted job.
class _NewApplicantsTag extends StatelessWidget {
  const _NewApplicantsTag({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => TintBadge(
    text: AppLocalizations.of(context).workNewApplicants(count),
    icon: Icons.person_add_alt_1_rounded,
    color: AppColors.white,
    background: AppColors.brandOrange,
  );
}

/// The small "something new here" dot (no count), as on the Chat tab.
class NewDot extends StatelessWidget {
  const NewDot({super.key, this.color = AppColors.brandOrange});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: AppSizes.unreadDot - 2,
    height: AppSizes.unreadDot - 2,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// The worker's side of a job in words, colour and icon (PRD 7.3-7.6). It
/// follows the employer: paid, finished, cancelled.
(String, StatusTone, IconData) workStageLabel(
  AppLocalizations l10n,
  MyApplication a,
) {
  if (a.needsWageReconfirm) {
    return (l10n.wageNeedsAnswer, StatusTone.warning, Icons.hourglass_empty);
  }
  return switch (a.stage) {
    WorkStage.waiting => (
      l10n.appSubmitted,
      StatusTone.neutral,
      Icons.schedule_send_outlined,
    ),
    WorkStage.accepted => (
      l10n.stageAccepted,
      StatusTone.neutral,
      Icons.hourglass_top,
    ),
    WorkStage.working => (
      l10n.stageWorking,
      StatusTone.success,
      Icons.engineering_outlined,
    ),
    WorkStage.claimed => (
      l10n.workStatusClaimed,
      StatusTone.warning,
      Icons.report_outlined,
    ),
    WorkStage.paidOut => (
      l10n.stagePaidOut,
      StatusTone.success,
      Icons.account_balance_wallet_outlined,
    ),
    WorkStage.refunded => (
      l10n.workStatusRefunded,
      StatusTone.danger,
      Icons.undo,
    ),
    WorkStage.rejected => (
      l10n.appRejected,
      StatusTone.danger,
      Icons.cancel_outlined,
    ),
    WorkStage.withdrawn => (l10n.appWithdrawn, StatusTone.danger, Icons.undo),
    WorkStage.cancelled => (
      l10n.jobStatusCancelled,
      StatusTone.danger,
      Icons.block,
    ),
  };
}

(StatusTone, IconData) jobStatusTone(String status) => switch (status) {
  'in_progress' => (StatusTone.success, Icons.engineering_outlined),
  'completed' => (StatusTone.success, Icons.check_circle_outline),
  'awaiting_payment' => (StatusTone.warning, Icons.payments_outlined),
  'cancelled' || 'expired' => (StatusTone.danger, Icons.block),
  _ => (StatusTone.neutral, Icons.campaign_outlined),
};
