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
import '../../applications/logic/applications_providers.dart';
import '../../applications/logic/cv_builder.dart';
import '../../applications/ui/action_messages.dart';
import '../../jobs/logic/job_feed_providers.dart';
import '../../jobs/ui/job_widgets.dart';
import '../data/invitations_repository.dart';
import '../logic/invitations_providers.dart';

/// The worker's invitations (F-AI-08) on their own page, e.g. from a
/// notification. Kerjaku shows the same list in its "Undangan" tab.
class InvitationsScreen extends StatelessWidget {
  const InvitationsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(context).inviteTitle)),
    body: const InvitationsList(),
  );
}

/// Each invitation as a row (photo, title, wage, place, date) with
/// Tolak (red X), Nego upah, and Terima side by side.
/// Nobody is put on a job without pressing Terima.
class InvitationsList extends ConsumerStatefulWidget {
  const InvitationsList({super.key});

  @override
  ConsumerState<InvitationsList> createState() => _InvitationsListState();
}

class _InvitationsListState extends ConsumerState<InvitationsList> {
  @override
  void initState() {
    super.initState();
    // "Dilihat" for the employer's status list.
    ref.read(invitationsRepositoryProvider).markSeen().ignore();
  }

  void _refresh() {
    ref.invalidate(myInvitationsProvider);
    ref.invalidate(myApplicationsProvider);
  }

  Future<void> _accept(Invitation inv) async {
    final l10n = AppLocalizations.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.inviteAcceptTitle(inv.jobTitle)),
        content: Text(l10n.inviteAcceptBody(formatRupiah(inv.wage))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.trustCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.inviteAccept),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final ok = await runAction(context, () async {
      // The same CV as a normal application (F-AI-03), from the user's data.
      final job = await ref.read(jobFeedRepositoryProvider).job(inv.jobId);
      final source = await ref.read(applicationsRepositoryProvider).cvSource();
      final cv = buildCv(
        source,
        jobText: [
          job?.title ?? inv.jobTitle,
          job?.description ?? '',
          ...?job?.responsibilities,
          ...?job?.qualifications,
        ].join(' '),
        summary: l10n.cvSummary(source.district, source.skills.join(', ')),
      );
      await ref
          .read(invitationsRepositoryProvider)
          .respond(inv.id, accept: true, cv: cv.toJson());
    });
    _refresh();
    if (!ok || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.inviteAcceptedMoved)));
    context.go('${AppRoutes.work}?tab=applied');
  }

  Future<void> _reject(Invitation inv) async {
    final l10n = AppLocalizations.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.inviteRejectTitle(inv.jobTitle)),
        content: Text(l10n.inviteRejectBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.trustCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.inviteReject),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    await runAction(
      context,
      () => ref
          .read(invitationsRepositoryProvider)
          .respond(inv.id, accept: false),
    );
    _refresh();
  }

  Future<void> _negotiate(Invitation inv) async {
    String? threadId;
    final ok = await runAction(context, () async {
      threadId = await ref
          .read(applicationsRepositoryProvider)
          .openChat(inv.jobId);
    }, notAllowed: AppLocalizations.of(context).errChatNotOpen);
    if (ok && mounted) context.push(AppRoutes.chat(threadId!));
  }

  String _status(AppLocalizations l10n, String status) => switch (status) {
    'accepted' => l10n.inviteStatusAccepted,
    'rejected' => l10n.inviteStatusRejected,
    'seen' => l10n.inviteStatusSeen,
    _ => l10n.inviteStatusSent,
  };

  /// Shorter than the app's main buttons so a list of invitations stays
  /// light; the red X is exactly as wide as the photo above it. Each still
  /// has a 48 dp tap area.
  Widget _buttons(AppLocalizations l10n, Invitation inv) {
    const height = Size(0, AppSizes.inviteButton);
    const padding = EdgeInsets.symmetric(horizontal: AppSpacing.xs);
    const text = AppTypography.label;
    return Row(
      children: [
        SizedBox(
          width: AppSizes.listThumb,
          child: Tooltip(
            message: l10n.inviteReject,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: AppColors.white,
                minimumSize: height,
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              onPressed: () => _reject(inv),
              child: Icon(Icons.close, semanticLabel: l10n.inviteReject),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: height,
              padding: padding,
              textStyle: text,
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            onPressed: () => _negotiate(inv),
            child: Text(l10n.offerButton, maxLines: 1),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: height,
              padding: padding,
              textStyle: text,
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            onPressed: () => _accept(inv),
            child: Text(l10n.inviteAccept, maxLines: 1),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(myInvitationsProvider.future),
      child: AsyncBody<List<Invitation>>(
        value: ref.watch(myInvitationsProvider),
        onRetry: _refresh,
        builder: (items) => ListView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          children: [
            if (items.isEmpty)
              EmptyState(icon: Icons.mail_outline, text: l10n.inviteEmpty),
            for (final inv in items) ...[
              JobListRow(
                title: inv.jobTitle,
                photoPath: inv.photoPath,
                category: inv.category,
                lines: [
                  [
                    formatRupiah(inv.wage),
                    inv.districtName,
                    if (inv.startAt != null) formatDate(inv.startAt!),
                  ].join(dotSep),
                  if (!inv.open) _status(l10n, inv.status),
                ],
                onTap: () => context.push(AppRoutes.job(inv.jobId)),
                actions: inv.open ? _buttons(l10n, inv) : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The employer's side on the applicants screen: start auto-find. Once
/// invitations are out, one line says how many; a sent invitation does not
/// stay here as a card. Who accepts shows up as an applicant above.
class InvitationSection extends ConsumerWidget {
  const InvitationSection({super.key, required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final on = ref.watch(autoFindOnProvider(jobId)).value ?? false;
    final invites = ref.watch(jobInvitationsProvider(jobId)).value ?? const [];
    final job = ref.watch(jobDetailProvider(jobId)).value;
    if (!on && job?.status != 'open') return const SizedBox.shrink();
    final waiting = invites.where((i) => i.open).length;

    return Card(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.inviteSectionTitle, style: textTheme.titleMedium),
            if (!on) ...[
              Text(l10n.inviteSectionIntro),
              const SizedBox(height: AppSpacing.xs),
              FilledButton.icon(
                onPressed: () async {
                  await runAction(
                    context,
                    () => ref
                        .read(invitationsRepositoryProvider)
                        .startAutoFind(jobId),
                  );
                  ref.invalidate(autoFindOnProvider(jobId));
                  ref.invalidate(jobInvitationsProvider(jobId));
                },
                icon: const Icon(Icons.person_search_outlined),
                label: Text(l10n.inviteStart),
              ),
            ] else ...[
              Text(l10n.inviteSectionOn),
              const SizedBox(height: AppSpacing.xs),
              invites.isEmpty
                  ? InlineMessage.info(text: l10n.inviteNoneYet)
                  : InlineMessage.success(text: l10n.inviteSentCount(waiting)),
            ],
          ],
        ),
      ),
    );
  }
}
