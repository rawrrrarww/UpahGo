import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../live/data/live_session_repository.dart';
import '../../live/ui/live_entry.dart';
import '../../verification/logic/verification_providers.dart';
import '../../verification/logic/verification_status.dart';
import '../data/job_post_repository.dart';
import '../logic/job_draft.dart';
import '../logic/post_job_controller.dart';
import 'job_field_input.dart';
import 'job_form_sections.dart';
import 'job_labels.dart';

/// F-AI-07: tell, answer what is missing, check, "Posting saja".
class PostJobScreen extends ConsumerStatefulWidget {
  const PostJobScreen({super.key});

  @override
  ConsumerState<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends ConsumerState<PostJobScreen> {
  /// The posting AI consent, then the voice consent, then the voice chat;
  /// the transcript is handled like the "Susun lowongan" story.
  Future<void> _talk() async {
    final controller = ref.read(postJobControllerProvider.notifier);
    if (!await controller.hasConsent()) {
      if (!mounted) return;
      if (!await _askConsent()) return;
      if (!await controller.giveConsent()) return;
    }
    if (!mounted) return;
    final transcript = await startLiveTalk(context, ref, LiveFeature.jobPost);
    if (transcript == null || !mounted) return;
    await controller.describe(transcript, fromVoice: true);
  }

  Future<bool> _askConsent() async {
    final l10n = AppLocalizations.of(context);
    final agreed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.postConsent),
        content: Text(l10n.postConsentDetail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.obCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.obConsentAccept),
          ),
        ],
      ),
    );
    return agreed == true;
  }

  String _notice(AppLocalizations l10n, PostNotice notice) => switch (notice) {
    PostNotice.nothingUnderstood => l10n.postAiNothing,
    PostNotice.aiUnavailable => l10n.obAiUnavailable,
    PostNotice.dailyLimit => l10n.obDailyLimit,
    PostNotice.rejected => l10n.postRejected,
    PostNotice.restricted => l10n.postRestricted,
    PostNotice.startPast => l10n.postStartPast,
    PostNotice.photoFailed => l10n.jobPhotoFailed,
    PostNotice.failed => l10n.postFailed,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final verified =
        ref.watch(myVerificationStatusProvider).value ==
        VerificationStatus.verified;
    // "Posting dan cari pekerja": straight to the matching workers.
    ref.listen(postJobControllerProvider, (previous, next) {
      if (previous?.phase != PostPhase.done &&
          next.phase == PostPhase.done &&
          next.findWorkers) {
        context.pushReplacement(
          AppRoutes.suggestWorkers(
            next.jobId!,
            held: next.outcome == PublishOutcome.held,
          ),
        );
      }
    });
    final state = ref.watch(postJobControllerProvider);
    final controller = ref.read(postJobControllerProvider.notifier);
    final missing = state.draft.missing(ref.read(clockProvider)());

    final List<Widget> body;
    final List<Widget> actions;

    if (!verified) {
      // BR-01: only verified adults post.
      body = [InlineMessage.warning(text: l10n.postNeedVerified)];
      actions = [];
    } else {
      switch (state.phase) {
        case PostPhase.describe:
          // Two ways in, nothing to type here: talk it through with the AI,
          // or fill the form yourself (every voice feature has a
          // plain form).
          body = [
            const SizedBox(height: AppSpacing.md),
            Text(l10n.postHowTitle, style: textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.postHowBody,
              style: AppTypography.bodyLarge.copyWith(
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _ChoiceCard(
              icon: Icons.graphic_eq,
              title: l10n.liveStart,
              body: l10n.postAiChoiceBody,
              highlighted: true,
              busy: state.busy,
              busyLabel: l10n.postThinking,
              onTap: state.busy ? null : _talk,
            ),
            const SizedBox(height: AppSpacing.sm),
            _ChoiceCard(
              icon: Icons.edit_note,
              title: l10n.obUseForm,
              body: l10n.postFormChoiceBody,
              onTap: state.busy ? null : controller.openForm,
            ),
            const SizedBox(height: AppSpacing.lg),
            InlineMessage.info(text: l10n.postExample),
          ];
          actions = [];
        case PostPhase.consent:
          body = [
            Text(l10n.postConsent, style: textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.md),
            InlineMessage.info(text: l10n.postConsentDetail),
          ];
          actions = [
            BusyFilledButton(
              label: l10n.obConsentAccept,
              busyLabel: l10n.postThinking,
              busy: state.busy,
              onPressed: controller.acceptConsent,
            ),
            TextButton(
              onPressed: state.busy ? null : controller.openForm,
              child: Text(l10n.obUseForm),
            ),
          ];
        case PostPhase.asking:
          final field = state.asking!;
          body = [
            Text(fieldLabel(l10n, field), style: textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.md),
            if (field == JobField.category && state.suggestedGreen != null) ...[
              InlineMessage.info(
                text: l10n.postGreenHint(
                  categoryLabel(l10n, state.suggestedGreen!),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            JobFieldInput(key: ValueKey(field), field: field),
          ];
          actions = [
            FilledButton(
              onPressed: missing.contains(field)
                  ? null
                  : controller.confirmField,
              child: Text(l10n.commonContinue),
            ),
            TextButton(
              onPressed: controller.openForm,
              child: Text(l10n.obUseForm),
            ),
          ];
        case PostPhase.preview:
          body = [
            if (state.suggestedGreen != null &&
                state.draft.category == null) ...[
              const SizedBox(height: AppSpacing.sm),
              InlineMessage.info(
                text: l10n.postGreenHint(
                  categoryLabel(l10n, state.suggestedGreen!),
                ),
              ),
            ],
            const JobFormSections(),
            const SizedBox(height: AppSpacing.md),
          ];
          actions = [
            if (missing.isNotEmpty) ...[
              InlineMessage.info(
                text: l10n.postIncomplete(
                  missing.map((f) => fieldLabel(l10n, f)).join(', '),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            BusyFilledButton(
              label: l10n.postSubmit,
              busyLabel: l10n.commonLoading,
              busy: state.busy,
              onPressed: missing.isEmpty ? controller.publish : null,
            ),
            // PRD F-AI-07: second choice after the preview (F-AI-08).
            OutlinedButton.icon(
              onPressed: missing.isEmpty && !state.busy
                  ? () => controller.publish(autoFind: true)
                  : null,
              icon: const Icon(Icons.person_search_outlined),
              label: Text(l10n.postSubmitAndFind),
            ),
          ];
        case PostPhase.done:
          final held = state.outcome == PublishOutcome.held;
          body = [
            const SizedBox(height: AppSpacing.xxl),
            Center(
              child: HeroIconBadge(
                icon: held ? Icons.hourglass_top : Icons.check_circle_outline,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              held ? l10n.postHeldTitle : l10n.postDoneTitle,
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              held ? l10n.postHeldBody : l10n.postDoneBody,
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge,
            ),
          ];
          actions = [
            FilledButton(
              onPressed: () => context.pop(),
              child: Text(l10n.postBackHome),
            ),
          ];
      }
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: Text(l10n.postTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                key: ValueKey(state.phase),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.gutter,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...body,
                    if (state.notice != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      InlineMessage.error(text: _notice(l10n, state.notice!)),
                    ],
                  ],
                ),
              ),
            ),
            if (actions.isNotEmpty) BottomActionArea(children: actions),
          ],
        ),
      ),
    );
  }
}

/// One big way to start a posting: icon, name, one line about it.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
    this.highlighted = false,
    this.busy = false,
    this.busyLabel,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback? onTap;
  final bool highlighted;
  final bool busy;
  final String? busyLabel;

  @override
  Widget build(BuildContext context) {
    final foreground = highlighted ? AppColors.white : AppColors.orangeText;
    return Semantics(
      button: true,
      child: Material(
        color: highlighted ? AppColors.burntOrange : AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: highlighted
              ? BorderSide.none
              : const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: AppSizes.buttonHeight,
                  height: AppSizes.buttonHeight,
                  decoration: BoxDecoration(
                    color: highlighted
                        ? AppColors.orangeText
                        : AppColors.paleOrange,
                    shape: BoxShape.circle,
                  ),
                  child: busy
                      ? const Padding(
                          padding: EdgeInsets.all(AppSpacing.md),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : Icon(icon, color: foreground),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.labelButton.copyWith(
                          color: highlighted ? AppColors.white : AppColors.ink,
                        ),
                      ),
                      Text(
                        busy ? busyLabel ?? body : body,
                        style: AppTypography.body.copyWith(
                          color: highlighted
                              ? AppColors.white
                              : AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: foreground),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
