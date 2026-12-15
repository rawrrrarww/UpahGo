import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/admin_providers.dart';

/// Read-only views of everything that happens in the app: the activity
/// feed, every job (with its applicants, payment and chats), every chat,
/// every money movement and every review.

DateTime? _date(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;

String _when(Object? v) {
  final d = _date(v);
  return d == null ? '' : '${formatDate(d)}$dotSep${formatTime(d)}';
}

int _int(Object? v) => (v as num?)?.toInt() ?? 0;

/// A list page with pull to refresh and an empty state.
class _MonitorList extends StatelessWidget {
  const _MonitorList({
    required this.value,
    required this.onRefresh,
    required this.itemBuilder,
    this.header,
  });

  final AsyncValue<List<Map<String, dynamic>>> value;
  final Future<void> Function() onRefresh;
  final Widget Function(BuildContext, Map<String, dynamic>) itemBuilder;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: AsyncBody<List<Map<String, dynamic>>>(
        value: value,
        onRetry: onRefresh,
        builder: (items) => ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          children: [
            ?header,
            if (items.isEmpty)
              EmptyState(icon: Icons.inbox_rounded, text: l10n.adminNothingYet),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: itemBuilder(context, item),
              ),
          ],
        ),
      ),
    );
  }
}

/// One row: icon bubble, title, lines under it, something on the right.
class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    this.lines = const [],
    this.trailing,
    this.onTap,
    this.iconBackground = AppColors.paleOrange,
    this.iconColor = AppColors.brandOrange,
  });

  final IconData icon;
  final String title;
  final List<String> lines;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color iconBackground;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.all(AppSpacing.sm),
    onTap: onTap,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconBubble(
          icon: icon,
          background: iconBackground,
          foreground: iconColor,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.label),
              for (final line in lines)
                if (line.isNotEmpty)
                  Text(
                    line,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.chatTime.copyWith(
                      color: AppColors.inkMuted,
                    ),
                  ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.xs),
          trailing!,
        ],
      ],
    ),
  );
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, this.tone);

  final String text;
  final _Tone tone;

  @override
  Widget build(BuildContext context) => TintBadge(
    text: text,
    color: switch (tone) {
      _Tone.good => AppColors.onSuccessContainer,
      _Tone.bad => AppColors.onDangerContainer,
      _Tone.wait => AppColors.onWarningContainer,
      _Tone.plain => AppColors.orangeText,
    },
    background: switch (tone) {
      _Tone.good => AppColors.successContainer,
      _Tone.bad => AppColors.dangerContainer,
      _Tone.wait => AppColors.warningContainer,
      _Tone.plain => AppColors.paleOrange,
    },
  );
}

enum _Tone { good, bad, wait, plain }

String _jobStatus(AppLocalizations l10n, String? s) => switch (s) {
  'draft' => l10n.jobStatusDraft,
  'open' => l10n.jobStatusOpen,
  'awaiting_payment' => l10n.jobStatusAwaiting,
  'in_progress' => l10n.jobStatusInProgress,
  'completed' => l10n.jobStatusCompleted,
  'cancelled' => l10n.jobStatusCancelled,
  _ => l10n.jobStatusExpired,
};

_Tone _jobTone(String? s) => switch (s) {
  'completed' => _Tone.good,
  'cancelled' || 'expired' => _Tone.bad,
  'awaiting_payment' => _Tone.wait,
  _ => _Tone.plain,
};

String _paymentStatus(AppLocalizations l10n, String? s) => switch (s) {
  'paid' => l10n.adminPaymentPaid,
  'expired' => l10n.adminPaymentExpired,
  'refunded' => l10n.adminPaymentRefunded,
  _ => l10n.adminPaymentPending,
};

_Tone _paymentTone(String? s) => switch (s) {
  'paid' => _Tone.good,
  'expired' => _Tone.bad,
  'refunded' => _Tone.plain,
  _ => _Tone.wait,
};

// ---------------------------------------------------------------------------

/// Everything that happened lately, newest first.
class AdminActivityPage extends ConsumerWidget {
  const AdminActivityPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return _MonitorList(
      value: ref.watch(adminActivityProvider),
      onRefresh: () => ref.refresh(adminActivityProvider.future),
      itemBuilder: (context, e) {
        final name = e['actor'] as String? ?? '-';
        final amount = e['amount'] as num?;
        final (icon, text) = switch (e['kind']) {
          'user_joined' => (
            Icons.person_add_rounded,
            l10n.adminActUserJoined(name),
          ),
          'job_posted' => (
            Icons.post_add_rounded,
            l10n.adminActJobPosted(name),
          ),
          'application' => (
            Icons.description_rounded,
            l10n.adminActApplication(name),
          ),
          'payment_paid' => (
            Icons.qr_code_2_rounded,
            l10n.adminActPaymentPaid(name),
          ),
          'work_done' => (Icons.task_alt_rounded, l10n.adminActWorkDone(name)),
          'review' => (Icons.star_rounded, l10n.adminActReview(name)),
          'report' => (Icons.flag_rounded, l10n.adminActReport(name)),
          _ => (Icons.north_east_rounded, l10n.adminActPayout(name)),
        };
        final kind = e['kind'];
        final extra = amount == null
            ? ''
            : kind == 'review'
            ? '${amount.toInt()} ★'
            : formatRupiah(amount.toInt());
        final jobId = e['job_id'] as String?;
        return _Row(
          icon: icon,
          title: text,
          lines: [
            [
              if ((e['title'] as String?)?.isNotEmpty ?? false)
                e['title'] as String,
              if (extra.isNotEmpty) extra,
            ].join(dotSep),
            _when(e['at']),
          ],
          onTap: jobId == null ? null : () => openAdminJob(context, jobId),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------

/// Every job, filtered by status and searched by title, poster or district.
class AdminAllJobsPage extends ConsumerStatefulWidget {
  const AdminAllJobsPage({super.key});

  @override
  ConsumerState<AdminAllJobsPage> createState() => _AdminAllJobsPageState();
}

class _AdminAllJobsPageState extends ConsumerState<AdminAllJobsPage> {
  String? _status;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filter = (_status, _query);
    final statuses = [
      'open',
      'awaiting_payment',
      'in_progress',
      'completed',
      'cancelled',
      'expired',
    ];
    return _MonitorList(
      value: ref.watch(adminAllJobsProvider(filter)),
      onRefresh: () => ref.refresh(adminAllJobsProvider(filter).future),
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: l10n.adminSearchJobs,
            ),
            onSubmitted: (v) => setState(() => _query = v),
          ),
          PillTabs<String?>(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            selected: _status,
            onSelected: (s) => setState(() => _status = s),
            tabs: [
              PillTab(null, l10n.filterAllStatus),
              for (final s in statuses) PillTab(s, _jobStatus(l10n, s)),
            ],
          ),
        ],
      ),
      itemBuilder: (context, j) => _Row(
        icon: Icons.work_rounded,
        title: j['title'] as String? ?? '',
        lines: [
          [
            l10n.adminJobPoster(j['poster_name'] as String? ?? '-'),
            j['district_name'] as String? ?? '',
          ].join(dotSep),
          [
            formatRupiah(_int(j['wage_per_worker'])),
            l10n.adminJobApplicants(
              _int(j['applicants']),
              _int(j['accepted']),
              _int(j['workers_needed']),
            ),
          ].join(dotSep),
          _when(j['created_at']),
        ],
        trailing: _Badge(
          _jobStatus(l10n, j['status'] as String?),
          _jobTone(j['status'] as String?),
        ),
        onTap: () => openAdminJob(context, j['job_id'] as String),
      ),
    );
  }
}

/// Opens one job in full.
Future<void> openAdminJob(BuildContext context, String jobId) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => _AdminJobPage(jobId: jobId)));

class _AdminJobPage extends ConsumerWidget {
  const _AdminJobPage({required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(adminJobDetailProvider(jobId));
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(value.value?['job']?['title'] as String? ?? ''),
      ),
      body: AsyncBody<Map<String, dynamic>>(
        value: value,
        onRetry: () => ref.invalidate(adminJobDetailProvider(jobId)),
        builder: (d) {
          final job = d['job'] as Map<String, dynamic>;
          final apps = (d['applications'] as List).cast<Map<String, dynamic>>();
          final threads = (d['threads'] as List).cast<Map<String, dynamic>>();
          final payment = d['payment'] as Map<String, dynamic>?;
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xl,
            ),
            children: [
              SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xxs,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.adminJobPoster(
                              job['poster_name'] as String? ?? '-',
                            ),
                            style: AppTypography.label,
                          ),
                        ),
                        _Badge(
                          _jobStatus(l10n, job['status'] as String?),
                          _jobTone(job['status'] as String?),
                        ),
                      ],
                    ),
                    Text(
                      [
                        job['district_name'] as String? ?? '',
                        if (_date(job['start_at']) case final d?) formatDate(d),
                        job['working_hours'] as String? ?? '',
                      ].join(dotSep),
                      style: AppTypography.body.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                    Text(
                      '${formatRupiah(_int(job['wage_per_worker']))} × '
                      '${_int(job['workers_needed'])} = '
                      '${formatRupiah(_int(job['total_wage']))}',
                      style: AppTypography.label.copyWith(
                        color: AppColors.orangeText,
                      ),
                    ),
                    if ((job['description'] as String?)?.isNotEmpty ?? false)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Text(
                          job['description'] as String,
                          style: AppTypography.body,
                        ),
                      ),
                  ],
                ),
              ),
              SectionTitle(
                title: l10n.adminJobPayment,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xxs,
                  AppSpacing.lg,
                  AppSpacing.xxs,
                  AppSpacing.xs,
                ),
              ),
              if (payment == null)
                _Row(
                  icon: Icons.qr_code_2_rounded,
                  title: l10n.adminJobNoPayment,
                )
              else
                _Row(
                  icon: Icons.qr_code_2_rounded,
                  title: formatRupiah(_int(payment['total_amount'])),
                  lines: [_when(payment['paid_at'] ?? payment['created_at'])],
                  trailing: _Badge(
                    _paymentStatus(l10n, payment['status'] as String?),
                    _paymentTone(payment['status'] as String?),
                  ),
                ),
              SectionTitle(
                title: '${l10n.adminJobApplicantsTitle} (${apps.length})',
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xxs,
                  AppSpacing.lg,
                  AppSpacing.xxs,
                  AppSpacing.xs,
                ),
              ),
              if (apps.isEmpty)
                Text(
                  l10n.adminNothingYet,
                  style: AppTypography.body.copyWith(color: AppColors.inkMuted),
                ),
              for (final a in apps)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: _Row(
                    icon: Icons.person_rounded,
                    title: a['worker_name'] as String? ?? '-',
                    lines: [
                      [
                        formatRupiah(_int(a['agreed_wage'])),
                        _workStatus(l10n, a['work_status'] as String?),
                      ].join(dotSep),
                      _when(a['created_at']),
                    ],
                    trailing: _appBadge(l10n, a['status'] as String?),
                  ),
                ),
              SectionTitle(
                title: '${l10n.adminJobChatsTitle} (${threads.length})',
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xxs,
                  AppSpacing.lg,
                  AppSpacing.xxs,
                  AppSpacing.xs,
                ),
              ),
              if (threads.isEmpty)
                Text(
                  l10n.adminNothingYet,
                  style: AppTypography.body.copyWith(color: AppColors.inkMuted),
                ),
              for (final t in threads)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: _Row(
                    icon: Icons.chat_bubble_rounded,
                    title: t['worker_name'] as String? ?? '-',
                    lines: [
                      l10n.adminChatCount(_int(t['messages'])),
                      _when(t['last_at']),
                    ],
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.brandOrange,
                    ),
                    onTap: () => _openChat(
                      context,
                      t['thread_id'] as String,
                      '${job['poster_name']} ↔ ${t['worker_name']}',
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  String _workStatus(AppLocalizations l10n, String? s) => switch (s) {
    'working' => l10n.workStatusWorking,
    'completed' => l10n.jobStatusCompleted,
    'no_show_claimed' => l10n.workStatusClaimed,
    'released' => l10n.workStatusReleased,
    'refunded' => l10n.workStatusRefunded,
    _ => '',
  };

  Widget _appBadge(AppLocalizations l10n, String? s) => switch (s) {
    'accepted' => _Badge(l10n.adminAppAccepted, _Tone.good),
    'rejected' => _Badge(l10n.adminAppRejected, _Tone.bad),
    'withdrawn' => _Badge(l10n.adminAppWithdrawn, _Tone.bad),
    _ => _Badge(l10n.adminAppSubmitted, _Tone.wait),
  };
}

// ---------------------------------------------------------------------------

/// Every chat, latest first; tap to read it.
class AdminChatsPage extends ConsumerWidget {
  const AdminChatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return _MonitorList(
      value: ref.watch(adminThreadsProvider),
      onRefresh: () => ref.refresh(adminThreadsProvider.future),
      itemBuilder: (context, t) {
        final between = l10n.adminChatBetween(
          t['employer_name'] as String? ?? '-',
          t['worker_name'] as String? ?? '-',
        );
        return _Row(
          icon: Icons.forum_rounded,
          title: between,
          lines: [
            t['job_title'] as String? ?? '',
            [
              l10n.adminChatCount(_int(t['messages'])),
              _when(t['last_at']),
            ].join(dotSep),
          ],
          trailing: const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.brandOrange,
          ),
          onTap: () => _openChat(context, t['thread_id'] as String, between),
        );
      },
    );
  }
}

Future<void> _openChat(BuildContext context, String threadId, String title) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _AdminChatPage(threadId: threadId, title: title),
      ),
    );

/// One chat as bubbles: employer on the left, worker on the right.
class _AdminChatPage extends ConsumerWidget {
  const _AdminChatPage({required this.threadId, required this.title});

  final String threadId;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: Text(title)),
      body: AsyncBody<List<Map<String, dynamic>>>(
        value: ref.watch(adminThreadMessagesProvider(threadId)),
        onRetry: () => ref.invalidate(adminThreadMessagesProvider(threadId)),
        builder: (messages) => messages.isEmpty
            ? EmptyState(
                icon: Icons.forum_rounded,
                text: l10n.chatNoMessagesYet,
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [for (final m in messages) _bubble(l10n, m)],
              ),
      ),
    );
  }

  Widget _bubble(AppLocalizations l10n, Map<String, dynamic> m) {
    final right = m['from_employer'] != true;
    final text = switch (m['kind']) {
      'voice' => l10n.chatVoicePreview,
      'wage_offer' => l10n.adminChatOffer(
        formatRupiah(_int(m['offered_wage'])),
      ),
      _ => m['body'] as String? ?? '',
    };
    return Align(
      alignment: right ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        margin: const EdgeInsets.only(bottom: AppSpacing.xs),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: right ? AppColors.paleOrange : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.card),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              m['sender_name'] as String? ?? '-',
              style: AppTypography.chatTime.copyWith(
                color: AppColors.orangeText,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(text, style: AppTypography.body),
            Text(
              _when(m['created_at']),
              style: AppTypography.chatTime.copyWith(color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

/// Every money movement: QRIS payments, wages, refunds and withdrawals.
class AdminMoneyPage extends ConsumerWidget {
  const AdminMoneyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return _MonitorList(
      value: ref.watch(adminTransactionsProvider),
      onRefresh: () => ref.refresh(adminTransactionsProvider.future),
      itemBuilder: (context, t) {
        final amount = _int(t['amount']);
        final kind = t['kind'] as String?;
        final label = switch (kind) {
          'payment' => l10n.adminMoneyPayment,
          'wage_release' => l10n.walletWage,
          'refund' => l10n.walletRefund,
          'payout' => l10n.walletPayout,
          'payout_reversal' => l10n.walletPayoutReversal,
          _ => l10n.walletPayment,
        };
        final incoming = amount > 0 && kind != 'payment';
        return _Row(
          icon: switch (kind) {
            'payment' => Icons.qr_code_2_rounded,
            'payout' => Icons.north_east_rounded,
            _ => Icons.south_west_rounded,
          },
          iconBackground: incoming
              ? AppColors.successContainer
              : AppColors.paleOrange,
          iconColor: incoming ? AppColors.success : AppColors.brandOrange,
          title: '$label$dotSep${t['user_name'] ?? '-'}',
          lines: [t['job_title'] as String? ?? '', _when(t['at'])],
          trailing: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: AppSpacing.xxs,
            children: [
              Text(
                formatRupiah(amount.abs()),
                style: AppTypography.label.copyWith(
                  fontWeight: FontWeight.w800,
                  color: incoming ? AppColors.success : AppColors.ink,
                ),
              ),
              if (kind == 'payment')
                _Badge(
                  _paymentStatus(l10n, t['status'] as String?),
                  _paymentTone(t['status'] as String?),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------

/// Every review, including ones not shown to users yet.
class AdminReviewsPage extends ConsumerWidget {
  const AdminReviewsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return _MonitorList(
      value: ref.watch(adminReviewsProvider),
      onRefresh: () => ref.refresh(adminReviewsProvider.future),
      itemBuilder: (context, r) => _Row(
        icon: Icons.star_rounded,
        title: l10n.adminReviewFor(
          r['reviewer_name'] as String? ?? '-',
          r['reviewee_name'] as String? ?? '-',
        ),
        lines: [
          r['comment'] as String? ?? '',
          [
            r['job_title'] as String? ?? '',
            _when(r['created_at']),
          ].join(dotSep),
        ],
        trailing: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: AppSpacing.xxs,
          children: [
            Text(
              '${_int(r['rating'])} ★',
              style: AppTypography.label.copyWith(color: AppColors.orangeText),
            ),
            if (r['visible'] != true)
              _Badge(l10n.adminReviewHidden, _Tone.wait),
          ],
        ),
      ),
    );
  }
}
