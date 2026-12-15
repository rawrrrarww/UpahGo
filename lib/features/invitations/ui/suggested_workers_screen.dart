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
import '../../../l10n/app_localizations.dart';
import '../../applications/data/applications_repository.dart';
import '../../applications/ui/action_messages.dart';
import '../../applications/ui/chat_screens.dart';
import '../../jobs/ui/job_widgets.dart';
import '../data/invitations_repository.dart';
import '../logic/invitations_providers.dart';

/// "Posting dan cari pekerja" (F-AI-08): right after posting, the workers
/// whose CV and portfolio fit the job best, with the reason. The top ones get
/// invited automatically; the employer may invite others by hand.
class SuggestedWorkersScreen extends ConsumerStatefulWidget {
  const SuggestedWorkersScreen({
    super.key,
    required this.jobId,
    this.held = false,
  });

  final String jobId;

  /// The job waits for admin review, so nobody can be invited yet.
  final bool held;

  @override
  ConsumerState<SuggestedWorkersScreen> createState() =>
      _SuggestedWorkersScreenState();
}

class _SuggestedWorkersScreenState
    extends ConsumerState<SuggestedWorkersScreen> {
  /// Invited from this screen, so the button flips without a reload.
  final _invited = <String>{};
  String? _busy;

  Future<void> _invite(SuggestedWorker worker) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = worker.workerId);
    try {
      await ref
          .read(invitationsRepositoryProvider)
          .inviteWorker(widget.jobId, worker.workerId);
      if (mounted) {
        setState(() => _invited.add(worker.workerId));
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.suggestSent(worker.name))),
        );
      }
    } on Object catch (e) {
      final code = e is ActionException ? e.code : '';
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (code) {
            'invite_limit' => l10n.errInviteLimit,
            'job_not_live' => l10n.suggestHeld,
            _ => actionError(l10n, e),
          }),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  List<String> _lines(AppLocalizations l10n, SuggestedWorker w) => [
    if (w.matchedSkills.isNotEmpty)
      l10n.reasonSkill(w.matchedSkills.join(', ')),
    if (w.matchedExperiences.isNotEmpty)
      l10n.suggestExperience(w.matchedExperiences.join(', ')),
    [
      if (w.distanceKm != null) distanceText(l10n, w.distanceKm),
      if (w.jobsCompleted > 0) l10n.reasonCompleted(w.jobsCompleted),
    ].join(dotSep),
  ].where((line) => line.isNotEmpty).toList();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final workers = ref.watch(suggestedWorkersProvider(widget.jobId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.suggestTitle)),
      body: AsyncBody<List<SuggestedWorker>>(
        value: workers,
        onRetry: () => ref.invalidate(suggestedWorkersProvider(widget.jobId)),
        // Once invited, a worker leaves this list: the invitation is on its
        // way, nothing more to do here.
        builder: (all) {
          final list = [
            for (final w in all)
              if (!w.invited && !_invited.contains(w.workerId)) w,
          ];
          return list.isEmpty
              ? EmptyState(
                  icon: all.isEmpty
                      ? Icons.person_search_outlined
                      : Icons.mark_email_read_outlined,
                  text: all.isEmpty
                      ? l10n.suggestEmpty
                      : l10n.suggestAllInvited,
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  itemCount: list.length + 1,
                  separatorBuilder: (_, i) => i == 0
                      ? const SizedBox.shrink()
                      : const Divider(height: 1),
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      // Only a held job needs a word: nobody can be invited.
                      return widget.held
                          ? Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: InlineMessage.warning(
                                text: l10n.suggestHeld,
                              ),
                            )
                          : const SizedBox(height: AppSpacing.xs);
                    }
                    final w = list[i - 1];
                    return _WorkerRow(
                      rank: i,
                      worker: w,
                      lines: _lines(l10n, w),
                      canInvite: !widget.held,
                      busy: _busy == w.workerId,
                      onInvite: _busy == null ? () => _invite(w) : null,
                    );
                  },
                );
        },
      ),
      bottomNavigationBar: BottomActionArea(
        children: [
          FilledButton(
            onPressed: () => context.go(AppRoutes.job(widget.jobId)),
            child: Text(l10n.suggestDone),
          ),
        ],
      ),
    );
  }
}

class _WorkerRow extends StatelessWidget {
  const _WorkerRow({
    required this.rank,
    required this.worker,
    required this.lines,
    required this.canInvite,
    required this.busy,
    required this.onInvite,
  });

  final int rank;
  final SuggestedWorker worker;
  final List<String> lines;
  final bool canInvite;
  final bool busy;
  final VoidCallback? onInvite;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final muted = AppTypography.body.copyWith(color: AppColors.inkMuted);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RatedAvatar(
            url: worker.avatarUrl,
            size: AppSizes.listThumb,
            rating: worker.rating,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$rank. ${worker.name}',
                  style: AppTypography.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  l10n.suggestScore(worker.score),
                  style: AppTypography.label.copyWith(
                    color: AppColors.burntOrange,
                  ),
                ),
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxs),
                    child: Text(line, style: muted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          if (canInvite)
            FilledButton(
              onPressed: onInvite,
              child: busy
                  ? const SizedBox.square(
                      dimension: AppSizes.rowIcon,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.suggestInvite),
            ),
        ],
      ),
    );
  }
}
