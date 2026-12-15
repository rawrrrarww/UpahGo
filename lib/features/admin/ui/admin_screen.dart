import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/app_localizations.dart';
import '../../applications/ui/action_messages.dart';
import '../../applications/ui/cv_pdf_button.dart';
import '../../trust/logic/trust_models.dart';
import '../../trust/ui/trust_widgets.dart';
import '../logic/admin_providers.dart';
import 'admin_monitor_pages.dart';

/// Admin / moderator (PRD Bab 4) as a dashboard: what waits for action and
/// the Bab 14 numbers first, then users, KTP checks, held jobs, reports and
/// no-show disputes. A side rail on a wide screen, a bottom bar on a narrow
/// one. Shown only to is_admin accounts; the server checks every call.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Groups for the side menu: the dashboard, what to watch, what to act on.
    final groups = <(String?, List<(IconData, String, Widget)>)>[
      (
        null,
        [
          (
            Icons.dashboard_rounded,
            l10n.adminTabDashboard,
            _DashboardPage(onOpen: _go),
          ),
        ],
      ),
      (
        l10n.adminGroupMonitor,
        [
          (
            Icons.bolt_rounded,
            l10n.adminTabActivity,
            const AdminActivityPage(),
          ),
          (Icons.people_rounded, l10n.adminTabUsers, const _UsersPage()),
          (Icons.work_rounded, l10n.adminTabAllJobs, const AdminAllJobsPage()),
          (Icons.forum_rounded, l10n.adminTabChats, const AdminChatsPage()),
          (
            Icons.account_balance_wallet_rounded,
            l10n.adminTabMoney,
            const AdminMoneyPage(),
          ),
          (Icons.star_rounded, l10n.adminTabReviews, const AdminReviewsPage()),
        ],
      ),
      (
        l10n.adminGroupAction,
        [
          (Icons.badge_rounded, l10n.adminTabVerify, const _VerifyTab()),
          (Icons.fact_check_rounded, l10n.adminTabModeration, const _JobsTab()),
          (Icons.flag_rounded, l10n.adminTabReports, const _ReportsTab()),
          (Icons.gavel_rounded, l10n.adminTabClaims, const _ClaimsTab()),
        ],
      ),
    ];
    final pages = [for (final g in groups) ...g.$2];
    final wide = MediaQuery.sizeOf(context).width >= AppSizes.adminWide;
    final body = IndexedStack(
      index: _index,
      children: [for (final p in pages) p.$3],
    );

    Widget menu({required bool inDrawer}) {
      var i = 0;
      return ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
        ),
        children: [
          for (final (title, items) in groups) ...[
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.xxs,
                ),
                child: Text(
                  title.toUpperCase(),
                  style: AppTypography.chatTime.copyWith(
                    color: AppColors.inkMuted,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            for (final (icon, label, _) in items)
              _MenuItem(
                icon: icon,
                label: label,
                selected: _index == i++,
                onTap: () {
                  _go(pages.indexWhere((p) => p.$2 == label));
                  if (inDrawer) Navigator.pop(context);
                },
              ),
          ],
        ],
      );
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: Text(pages[_index].$2)),
      drawer: wide
          ? null
          : Drawer(
              backgroundColor: AppColors.white,
              child: SafeArea(child: menu(inDrawer: true)),
            ),
      body: wide
          ? Row(
              children: [
                SizedBox(
                  width: AppSizes.adminMenu,
                  child: ColoredBox(
                    color: AppColors.white,
                    child: menu(inDrawer: false),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
    );
  }
}

/// One entry of the side menu; the open page is orange.
class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Material(
      color: selected ? AppColors.paleOrange : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.button),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.button),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: selected ? AppColors.brandOrange : AppColors.inkMuted,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.label.copyWith(
                    color: selected ? AppColors.orangeText : AppColors.ink,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Queue cards that open their page, then the totals in a grid.
class _DashboardPage extends ConsumerWidget {
  const _DashboardPage({required this.onOpen});

  /// Opens the page at this index of the shell.
  final void Function(int index) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final queues = [
      ('pending_verifications', l10n.adminTabVerify, Icons.badge_outlined, 7),
      ('held_jobs', l10n.adminTabModeration, Icons.fact_check_outlined, 8),
      ('open_reports', l10n.adminTabReports, Icons.flag_outlined, 9),
      ('open_claims', l10n.adminTabClaims, Icons.gavel_outlined, 10),
    ];
    final totals = <(String, String, IconData)>[
      ('users_total', l10n.adminMetricUsersTotal, Icons.people_outline),
      ('verified_users', l10n.adminMetricUsers, Icons.verified_user_outlined),
      ('suspended_users', l10n.adminMetricSuspended, Icons.block),
      ('jobs_open', l10n.adminMetricOpen, Icons.campaign_outlined),
      ('jobs_posted', l10n.adminMetricPosted, Icons.post_add),
      ('jobs_filled', l10n.adminMetricFilled, Icons.task_alt),
      ('green_jobs_filled', l10n.adminMetricGreenFilled, Icons.eco_outlined),
      ('green_workers', l10n.adminMetricGreenWorkers, Icons.park_outlined),
      ('payments_paid', l10n.adminMetricPaid, Icons.payments_outlined),
      ('wage_paid_total', l10n.adminMetricWageTotal, Icons.savings_outlined),
      ('payments_expired', l10n.adminMetricExpired, Icons.timer_off_outlined),
      ('no_show_claims', l10n.adminMetricClaims, Icons.person_off_outlined),
      ('reports_total', l10n.adminMetricReports, Icons.report_outlined),
      ('reports_resolved_48h', l10n.adminMetricReports48h, Icons.update),
      ('rating_avg', l10n.adminMetricRating, Icons.star_outline),
    ];
    String value(Map<String, dynamic> m, String key) {
      final v = m[key];
      if (v == null) return '-';
      if (key == 'wage_paid_total') return formatRupiah((v as num).toInt());
      return '$v';
    }

    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminMetricsProvider.future),
      child: AsyncBody<Map<String, dynamic>>(
        value: ref.watch(adminMetricsProvider),
        onRetry: () => ref.invalidate(adminMetricsProvider),
        builder: (m) => ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Text(l10n.adminNeedsAction, style: AppTypography.title),
            const SizedBox(height: AppSpacing.xs),
            _TileGrid(
              children: [
                for (final (key, label, icon, page) in queues)
                  _MetricTile(
                    icon: icon,
                    label: label,
                    value: value(m, key),
                    alert: ((m[key] as num?) ?? 0) > 0,
                    onTap: () => onOpen(page),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.adminOverview, style: AppTypography.title),
            const SizedBox(height: AppSpacing.xs),
            _TileGrid(
              children: [
                for (final (key, label, icon) in totals)
                  _MetricTile(icon: icon, label: label, value: value(m, key)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Two columns on a phone, more on a wide screen.
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = (constraints.maxWidth / AppSizes.adminTile).floor().clamp(
        2,
        6,
      );
      return GridView.count(
        crossAxisCount: columns,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: AppSpacing.xs,
        crossAxisSpacing: AppSpacing.xs,
        childAspectRatio: 1.15,
        children: children,
      );
    },
  );
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    this.alert = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;

  /// Something waits: tinted so it stands out.
  final bool alert;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    color: alert ? AppColors.paleOrange : AppColors.white,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: alert ? AppColors.orangeText : AppColors.inkMutedOnTint,
            ),
            const Spacer(),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.headline,
            ),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body.copyWith(
                color: alert ? AppColors.inkMutedOnTint : AppColors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Every user with status pills; tap for their CV and to suspend or
/// reactivate.
class _UsersPage extends ConsumerStatefulWidget {
  const _UsersPage();

  @override
  ConsumerState<_UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends ConsumerState<_UsersPage> {
  String _query = '';

  Future<void> _open(Map<String, dynamic> user) async {
    final l10n = AppLocalizations.of(context);
    final id = user['user_id'] as String;
    final name = user['full_name'] as String? ?? '';
    final active = user['account_status'] == 'active';
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.gutter,
            0,
            AppSpacing.gutter,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(name, style: AppTypography.title),
              Text(
                user['district_name'] as String? ?? '',
                style: AppTypography.body.copyWith(color: AppColors.inkMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(sheet);
                  try {
                    final cv = await ref
                        .read(adminRepositoryProvider)
                        .userCv(id);
                    if (mounted) await openCvView(context, cv);
                  } on Object {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.commonLoadError)),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.description_outlined),
                label: Text(l10n.cvViewButton),
              ),
              const SizedBox(height: AppSpacing.xs),
              if (user['is_admin'] != true &&
                  (user['account_status'] == 'active' ||
                      user['account_status'] == 'suspended'))
                FilledButton.icon(
                  style: active
                      ? FilledButton.styleFrom(
                          backgroundColor: AppColors.danger,
                        )
                      : null,
                  onPressed: () async {
                    Navigator.pop(sheet);
                    final sure = await confirmAction(
                      context,
                      title: active
                          ? l10n.adminSuspendTitle(name)
                          : l10n.adminActivateTitle(name),
                      body: active
                          ? l10n.adminSuspendBody
                          : l10n.adminActivateBody,
                      confirm: active
                          ? l10n.adminActionSuspend
                          : l10n.adminActivate,
                      cancel: l10n.trustCancel,
                      destructive: active,
                    );
                    if (!sure || !mounted) return;
                    await runAction(
                      context,
                      () => ref
                          .read(adminRepositoryProvider)
                          .setAccountStatus(id, active: !active),
                    );
                    ref.invalidate(adminUsersProvider(_query));
                    ref.invalidate(adminMetricsProvider);
                  },
                  icon: Icon(active ? Icons.block : Icons.lock_open),
                  label: Text(
                    active ? l10n.adminActionSuspend : l10n.adminActivate,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final users = ref.watch(adminUsersProvider(_query));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: TextField(
            decoration: InputDecoration(
              hintText: l10n.adminSearchUsers,
              prefixIcon: const Icon(Icons.search),
            ),
            textInputAction: TextInputAction.search,
            onSubmitted: (v) => setState(() => _query = v.trim()),
          ),
        ),
        Expanded(
          child: AsyncBody<List<Map<String, dynamic>>>(
            value: users,
            onRetry: () => ref.invalidate(adminUsersProvider(_query)),
            builder: (rows) => ListView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                if (rows.isEmpty)
                  EmptyState(
                    icon: Icons.person_search_outlined,
                    text: l10n.adminEmpty,
                  ),
                for (final u in rows)
                  Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: ListTile(
                      onTap: () => _open(u),
                      leading: const UserAvatar(
                        url: null,
                        size: AppSizes.minTouchTarget,
                      ),
                      title: Text(
                        u['full_name'] as String? ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.adminUserLine(
                              (u['jobs_posted'] as num?)?.toInt() ?? 0,
                              (u['applications'] as num?)?.toInt() ?? 0,
                              (u['jobs_completed'] as num?)?.toInt() ?? 0,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Wrap(
                            spacing: AppSpacing.xxs,
                            runSpacing: AppSpacing.xxs,
                            children: [
                              _verificationPill(
                                l10n,
                                u['verification_status'] as String?,
                              ),
                              if (u['account_status'] != 'active')
                                StatusPill(
                                  text: l10n.adminStatusSuspended,
                                  icon: Icons.block,
                                  tone: StatusTone.danger,
                                ),
                              if (u['is_admin'] == true)
                                StatusPill(
                                  text: l10n.adminTitle,
                                  icon: Icons.shield_outlined,
                                ),
                            ],
                          ),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _verificationPill(AppLocalizations l10n, String? status) =>
      switch (status) {
        'verified' => StatusPill(
          text: l10n.profileStatusVerified,
          icon: Icons.verified_outlined,
          tone: StatusTone.success,
        ),
        'pending_review' => StatusPill(
          text: l10n.adminStatusPending,
          icon: Icons.hourglass_empty,
          tone: StatusTone.warning,
        ),
        'rejected' => StatusPill(
          text: l10n.appRejected,
          icon: Icons.cancel_outlined,
          tone: StatusTone.danger,
        ),
        _ => StatusPill(
          text: l10n.adminStatusUnverified,
          icon: Icons.help_outline,
        ),
      };
}

/// A list tab with pull-to-refresh and the shared loading/error/empty states.
class _ListTab extends ConsumerWidget {
  const _ListTab({required this.provider, required this.item});

  final FutureProvider<List<Map<String, dynamic>>> provider;
  final Widget Function(BuildContext, WidgetRef, Map<String, dynamic>) item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(provider.future),
      child: AsyncBody<List<Map<String, dynamic>>>(
        value: ref.watch(provider),
        onRetry: () => ref.invalidate(provider),
        builder: (rows) => ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            if (rows.isEmpty)
              EmptyState(icon: Icons.inbox_outlined, text: l10n.adminEmpty),
            for (final row in rows)
              Card(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: item(context, ref, row),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> _act(
  BuildContext context,
  WidgetRef ref,
  FutureProvider<List<Map<String, dynamic>>> refresh,
  Future<void> Function() action,
) async {
  await runAction(context, action);
  ref.invalidate(refresh);
}

/// Opens a private file through a 5-minute signed link.
class _FileButton extends ConsumerWidget {
  const _FileButton({
    required this.bucket,
    required this.path,
    required this.label,
  });

  final String bucket;
  final String path;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TextButton.icon(
      icon: const Icon(Icons.image_outlined),
      label: Text(label),
      onPressed: () async {
        final url = await ref
            .read(adminRepositoryProvider)
            .fileUrl(bucket, path);
        if (url == null || !context.mounted) return;
        await showDialog<void>(
          context: context,
          builder: (_) =>
              Dialog(child: InteractiveViewer(child: Image.network(url))),
        );
      },
    );
  }
}

class _VerifyTab extends StatelessWidget {
  const _VerifyTab();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _ListTab(
      provider: adminVerificationsProvider,
      item: (context, ref, row) {
        final repo = ref.read(adminRepositoryProvider);
        final userId = row['user_id'] as String;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              row['full_name'] as String? ?? '',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              l10n.adminBirthDate(
                formatDate(DateTime.parse(row['birth_date'] as String)),
              ),
            ),
            if (row['ktp_image_path'] case final String path)
              _FileButton(bucket: 'ktp', path: path, label: l10n.adminKtpPhoto),
            if (row['selfie_image_path'] case final String path)
              _FileButton(bucket: 'ktp', path: path, label: l10n.adminSelfie),
            FilledButton(
              onPressed: () => _act(
                context,
                ref,
                adminVerificationsProvider,
                () => repo.decideVerification(userId, approve: true),
              ),
              child: Text(l10n.adminApprove),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: () => _act(
                context,
                ref,
                adminVerificationsProvider,
                () => repo.decideVerification(userId, approve: false),
              ),
              child: Text(l10n.adminReject),
            ),
          ],
        );
      },
    );
  }
}

class _JobsTab extends StatelessWidget {
  const _JobsTab();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _ListTab(
      provider: adminJobsProvider,
      item: (context, ref, row) {
        final repo = ref.read(adminRepositoryProvider);
        final jobId = row['job_id'] as String;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              row['title'] as String? ?? '',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              '${row['poster_name'] ?? ''}$dotSep${row['moderation_note'] ?? ''}',
            ),
            if ((row['description'] as String? ?? '').isNotEmpty)
              Text(row['description'] as String),
            FilledButton(
              onPressed: () => _act(
                context,
                ref,
                adminJobsProvider,
                () => repo.moderateJob(jobId, approve: true),
              ),
              child: Text(l10n.adminApprove),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: () => _act(
                context,
                ref,
                adminJobsProvider,
                () => repo.moderateJob(jobId, approve: false),
              ),
              child: Text(l10n.adminReject),
            ),
          ],
        );
      },
    );
  }
}

class _ReportsTab extends StatelessWidget {
  const _ReportsTab();

  static const _actions = [
    'none',
    'warning',
    'visibility_reduced',
    'suspended',
    'banned',
  ];

  String _actionText(AppLocalizations l10n, String action) => switch (action) {
    'none' => l10n.adminActionNone,
    'warning' => l10n.adminActionWarning,
    'visibility_reduced' => l10n.adminActionHide,
    'suspended' => l10n.adminActionSuspend,
    _ => l10n.adminActionBan,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _ListTab(
      provider: adminReportsProvider,
      item: (context, ref, row) {
        final repo = ref.read(adminRepositoryProvider);
        final category = ReportCategory.values
            .where((c) => c.slug == row['category'])
            .firstOrNull;
        final evidence = (row['evidence_paths'] as List? ?? const [])
            .cast<String>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              category == null ? '' : reportCategoryText(l10n, category),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              l10n.adminReportLine(
                row['reporter_name'] as String? ?? '',
                row['target_label'] as String? ?? row['target_type'] as String,
              ),
            ),
            if ((row['description'] as String? ?? '').isNotEmpty)
              Text(row['description'] as String),
            for (final path in evidence)
              _FileButton(
                bucket: 'report-evidence',
                path: path,
                label: l10n.reportPhoto,
              ),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (final action in _actions)
                  OutlinedButton(
                    onPressed: () => _act(
                      context,
                      ref,
                      adminReportsProvider,
                      () => repo.resolveReport(
                        row['report_id'] as String,
                        action,
                        null,
                      ),
                    ),
                    child: Text(_actionText(l10n, action)),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _ClaimsTab extends StatelessWidget {
  const _ClaimsTab();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _ListTab(
      provider: adminClaimsProvider,
      item: (context, ref, row) {
        final repo = ref.read(adminRepositoryProvider);
        final claimId = row['claim_id'] as String;
        final evidence = (row['rebuttal_evidence_paths'] as List? ?? const [])
            .cast<String>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              row['job_title'] as String? ?? '',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              l10n.adminClaimLine(
                row['employer_name'] as String? ?? '',
                row['worker_name'] as String? ?? '',
              ),
            ),
            Text(row['rebuttal_text'] as String? ?? ''),
            for (final path in evidence)
              _FileButton(
                bucket: 'report-evidence',
                path: path,
                label: l10n.reportPhoto,
              ),
            FilledButton(
              onPressed: () => _act(
                context,
                ref,
                adminClaimsProvider,
                () => repo.decideClaim(claimId, uphold: false),
              ),
              child: Text(l10n.adminClaimForWorker),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: () => _act(
                context,
                ref,
                adminClaimsProvider,
                () => repo.decideClaim(claimId, uphold: true),
              ),
              child: Text(l10n.adminClaimForEmployer),
            ),
          ],
        );
      },
    );
  }
}
