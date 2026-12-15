import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../applications/ui/action_messages.dart';
import '../data/evidence_picker.dart';
import '../logic/trust_models.dart';
import '../logic/trust_providers.dart';

String workStatusText(AppLocalizations l10n, String status) => switch (status) {
  'working' || 'completed' => l10n.workStatusWorking,
  'no_show_claimed' => l10n.workStatusClaimed,
  'released' => l10n.workStatusReleased,
  'refunded' => l10n.workStatusRefunded,
  _ => l10n.workStatusWaiting,
};

/// The worker reviews the employer after the wage was released.
class EmployerReviewButton extends ConsumerWidget {
  const EmployerReviewButton({
    super.key,
    required this.jobId,
    required this.posterId,
    required this.posterName,
  });

  final String jobId;
  final String posterId;
  final String posterName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final key = (jobId, posterId);
    final reviewed = ref.watch(hasReviewedProvider(key)).value;
    if (reviewed == null) return const SizedBox.shrink();
    if (reviewed) return InlineMessage.info(text: l10n.reviewDone);
    return OutlinedButton.icon(
      onPressed: () async {
        final ok = await showReviewDialog(
          context,
          ref,
          jobId: jobId,
          revieweeId: posterId,
          name: posterName,
        );
        if (ok) ref.invalidate(hasReviewedProvider(key));
      },
      icon: const Icon(Icons.star_outline),
      label: Text(l10n.reviewEmployerButton),
    );
  }
}

/// Stars 1-5 and an optional comment. True when the review was saved.
Future<bool> showReviewDialog(
  BuildContext context,
  WidgetRef ref, {
  required String jobId,
  required String revieweeId,
  required String name,
}) async {
  final result = await showDialog<(int, String)>(
    context: context,
    builder: (_) => _ReviewDialog(name: name),
  );
  if (result == null || !context.mounted) return false;
  return runAction(
    context,
    () => ref
        .read(trustRepositoryProvider)
        .review(jobId, revieweeId, rating: result.$1, comment: result.$2),
  );
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog({required this.name});

  final String name;

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  final _comment = TextEditingController();
  int _rating = 0;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.reviewDialogTitle(widget.name)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (var star = 1; star <= 5; star++)
                  IconButton(
                    tooltip: l10n.reviewStars(star),
                    isSelected: star <= _rating,
                    icon: Icon(
                      star <= _rating ? Icons.star : Icons.star_border,
                    ),
                    onPressed: () => setState(() => _rating = star),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _comment,
              maxLines: 3,
              maxLength: 1000,
              decoration: InputDecoration(labelText: l10n.reviewComment),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.reviewVisibility),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.trustCancel),
        ),
        FilledButton(
          onPressed: _rating == 0
              ? null
              : () => Navigator.pop(context, (_rating, _comment.text)),
          child: Text(l10n.reviewSend),
        ),
      ],
    );
  }
}

/// "Laporkan" for a job, a person, or a message (PRD 7.7).
Future<void> showReportSheet(
  BuildContext context, {
  required ReportTarget target,
  required String targetId,
}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ReportSheet(target: target, targetId: targetId),
  );
  if (sent == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).reportSent)),
    );
  }
}

String reportCategoryText(AppLocalizations l10n, ReportCategory c) =>
    switch (c) {
      ReportCategory.fraud => l10n.reportFraud,
      ReportCategory.moneyRequest => l10n.reportMoneyRequest,
      ReportCategory.harassment => l10n.reportHarassment,
      ReportCategory.illegalWork => l10n.reportIllegalWork,
      ReportCategory.childLabor => l10n.reportChildLabor,
      ReportCategory.fakeIdentity => l10n.reportFakeIdentity,
      ReportCategory.wageMismatch => l10n.reportWageMismatch,
      ReportCategory.wageNotReleased => l10n.reportWageNotReleased,
      ReportCategory.greenMislabel => l10n.reportGreenMislabel,
      ReportCategory.other => l10n.reportOther,
    };

class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet({required this.target, required this.targetId});

  final ReportTarget target;
  final String targetId;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  final _description = TextEditingController();
  ReportCategory? _category;
  List<String> _photos = const [];
  bool _busy = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _addPhotos() async {
    final picked = await ref
        .read(evidencePickerProvider)
        .pick(ReportDraft.maxPhotos - _photos.length);
    if (picked.isEmpty || !mounted) return;
    setState(
      () => _photos = [
        ..._photos,
        ...picked,
      ].take(ReportDraft.maxPhotos).toList(),
    );
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final ok = await runAction(
      context,
      () => ref
          .read(trustRepositoryProvider)
          .report(
            ReportDraft(
              target: widget.target,
              targetId: widget.targetId,
              category: _category!,
              description: _description.text,
              photoPaths: _photos,
            ),
          ),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.reportTitle, style: textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.reportPickCategory),
            RadioGroup<ReportCategory>(
              groupValue: _category,
              onChanged: (c) => setState(() => _category = c),
              child: Column(
                children: [
                  for (final c in ReportCategory.values)
                    RadioListTile<ReportCategory>(
                      value: c,
                      title: Text(reportCategoryText(l10n, c)),
                    ),
                ],
              ),
            ),
            TextField(
              controller: _description,
              maxLines: 3,
              maxLength: 2000,
              decoration: InputDecoration(labelText: l10n.reportDescription),
            ),
            if (_photos.isNotEmpty)
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final p in _photos)
                    InputChip(
                      avatar: CircleAvatar(backgroundImage: FileImage(File(p))),
                      label: Text(l10n.reportPhoto),
                      onDeleted: () =>
                          setState(() => _photos = [..._photos]..remove(p)),
                    ),
                ],
              ),
            if (_photos.length < ReportDraft.maxPhotos)
              TextButton.icon(
                onPressed: _busy ? null : _addPhotos,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(l10n.reportAddPhoto),
              ),
            const SizedBox(height: AppSpacing.sm),
            BusyFilledButton(
              label: l10n.reportSend,
              busyLabel: l10n.commonLoading,
              busy: _busy,
              onPressed: _category == null ? null : _send,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}

/// The worker's side of a no-show claim: answer within 24 hours (BR-11).
class NoShowPanel extends ConsumerWidget {
  const NoShowPanel({super.key, required this.applicationId});

  final String applicationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final claim = ref.watch(noShowClaimProvider(applicationId)).value;
    if (claim == null) return const SizedBox.shrink();
    if (claim.status == 'rebutted') {
      return InlineMessage.info(text: l10n.noShowRebutted);
    }
    if (!claim.canRebut(DateTime.now())) {
      return InlineMessage.info(text: l10n.noShowClosed);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InlineMessage.warning(
          text: l10n.noShowWorkerNotice(
            formatDate(claim.deadline),
            formatMinutes(claim.deadline.hour * 60 + claim.deadline.minute),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        FilledButton(
          onPressed: () async {
            final sent = await showModalBottomSheet<bool>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              builder: (_) => _RebutSheet(claimId: claim.id),
            );
            if (sent == true) {
              ref.invalidate(noShowClaimProvider(applicationId));
            }
          },
          child: Text(l10n.noShowRebutButton),
        ),
      ],
    );
  }
}

class _RebutSheet extends ConsumerStatefulWidget {
  const _RebutSheet({required this.claimId});

  final String claimId;

  @override
  ConsumerState<_RebutSheet> createState() => _RebutSheetState();
}

class _RebutSheetState extends ConsumerState<_RebutSheet> {
  final _text = TextEditingController();
  List<String> _photos = const [];
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final ok = await runAction(
      context,
      () => ref
          .read(trustRepositoryProvider)
          .rebut(widget.claimId, _text.text.trim(), _photos),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.noShowRebutButton,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _text,
              minLines: 3,
              maxLines: 6,
              maxLength: 2000,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l10n.noShowRebutHint),
            ),
            if (_photos.isNotEmpty) Text(l10n.noShowPhotos(_photos.length)),
            if (_photos.length < ReportDraft.maxPhotos)
              TextButton.icon(
                onPressed: _busy
                    ? null
                    : () async {
                        final picked = await ref
                            .read(evidencePickerProvider)
                            .pick(ReportDraft.maxPhotos - _photos.length);
                        if (picked.isNotEmpty && mounted) {
                          setState(() => _photos = [..._photos, ...picked]);
                        }
                      },
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(l10n.reportAddPhoto),
              ),
            const SizedBox(height: AppSpacing.sm),
            BusyFilledButton(
              label: l10n.noShowRebutSend,
              busyLabel: l10n.commonLoading,
              busy: _busy,
              onPressed: _text.text.trim().isEmpty ? null : _send,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}

/// Visible reviews of one person (PRD 7.6).
Future<void> showReviewsSheet(
  BuildContext context, {
  required String userId,
  required String name,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _ReviewsSheet(userId: userId, name: name),
);

class _ReviewsSheet extends StatelessWidget {
  const _ReviewsSheet({required this.userId, required this.name});

  final String userId;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.6,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.reviewsOf(name), style: textTheme.headlineSmall),
            Expanded(child: ReviewList(userId: userId)),
          ],
        ),
      ),
    );
  }
}

/// Visible reviews of one person, with loading, error and empty states.
class ReviewList extends ConsumerWidget {
  const ReviewList({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final reviews = ref.watch(reviewsOfProvider(userId));
    return AsyncBody<List<ReviewItem>>(
      value: reviews,
      onRetry: () => ref.invalidate(reviewsOfProvider(userId)),
      builder: (list) => list.isEmpty
          ? EmptyState(icon: Icons.star_border, text: l10n.profileNoReviews)
          : ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, i) => ReviewTile(review: list[i]),
            ),
    );
  }
}

/// One review like a store or maps app: initial, name and date, stars,
/// the job it was for, then the words.
class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review});

  final ReviewItem review;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final r = review;
    final name = r.reviewerName.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: AppSizes.chatAvatar / 2,
            backgroundColor: AppColors.paleOrange,
            child: Text(
              name.isEmpty ? '?' : name[0].toUpperCase(),
              style: AppTypography.titleSmall.copyWith(
                color: AppColors.orangeText,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleSmall,
                      ),
                    ),
                    Text(
                      formatDate(r.createdAt),
                      style: AppTypography.chatTime.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Semantics(
                  label: l10n.reviewStars(r.rating),
                  excludeSemantics: true,
                  child: Row(
                    children: [
                      for (var i = 1; i <= 5; i++)
                        Icon(
                          i <= r.rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: AppSizes.chatTick,
                          color: i <= r.rating
                              ? AppColors.brightOrange
                              : AppColors.border,
                        ),
                    ],
                  ),
                ),
                if (r.jobTitle.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      r.jobTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.chatTime.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ),
                if (r.comment?.trim().isNotEmpty ?? false)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(r.comment!, style: AppTypography.body),
                  ),
                if (r.hiddenUntil != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.visibility_off_outlined,
                          size: AppSizes.tagIcon,
                          color: AppColors.inkMuted,
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Expanded(
                          child: Text(
                            l10n.reviewHiddenUntil(formatDate(r.hiddenUntil!)),
                            style: AppTypography.chatTime.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
