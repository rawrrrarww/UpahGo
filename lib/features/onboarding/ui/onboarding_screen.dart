import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/logic/auth_providers.dart';
import '../../profile/ui/avatar_editor.dart';
import '../logic/onboarding_controller.dart';
import '../logic/onboarding_draft.dart';
import 'answer_bar.dart';
import 'onboarding_texts.dart';
import 'profile_summary.dart';
import '../../../core/widgets/async_views.dart';

/// F-AI-01: a chat that collects the profile, one topic per turn, ending in
/// an editable summary that doubles as the plain form fallback.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key, this.editing = false});

  /// Opened from Profil: go straight to the editable summary.
  final bool editing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(onboardingControllerProvider);
    final state = switch (async) {
      AsyncData(:final value) => value,
      _ => null,
    };

    if (state == null) {
      return Scaffold(
        body: Center(
          child: async.hasError
              ? Padding(
                  padding: const EdgeInsets.all(AppSpacing.gutter),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InlineMessage.error(text: l10n.loadingStatusError),
                      const SizedBox(height: AppSpacing.lg),
                      FilledButton(
                        onPressed: () =>
                            ref.invalidate(onboardingControllerProvider),
                        child: Text(l10n.commonRetry),
                      ),
                    ],
                  ),
                )
              : const QuietLoader(),
        ),
      );
    }

    const total = 9;
    final isSummary = editing || state.step == OnboardingStep.summary;

    return Scaffold(
      // "Ubah profil" is a normal page with Back; signing out stays on
      // Profil. During first-time onboarding the way out is sign-out.
      appBar: editing
          ? AppBar(title: Text(l10n.profileEdit))
          : AppBar(
              title: StepProgressBar(
                step: state.step.index + 1,
                total: total,
                semanticLabel: l10n.obProgressLabel(
                  state.step.index + 1,
                  total,
                ),
              ),
              actions: [
                IconButton(
                  tooltip: l10n.commonSignOut,
                  icon: const Icon(Icons.logout),
                  onPressed: () => ref.read(authRepositoryProvider).signOut(),
                ),
              ],
            ),
      body: SafeArea(
        child: isSummary
            ? ProfileSummary(
                state: state,
                onSaved: editing ? () => context.pop() : null,
                header: editing ? const AvatarEditor() : null,
              )
            : Column(
                children: [
                  Expanded(
                    child: _Transcript(
                      state: state,
                      onRetryLive: () => ref
                          .read(onboardingControllerProvider.notifier)
                          .retryLive(),
                    ),
                  ),
                  // Remounted per turn so each question starts clean.
                  Flexible(
                    child: SingleChildScrollView(
                      child: AnswerBar(key: ValueKey(state.step), state: state),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Transcript extends StatelessWidget {
  const _Transcript({required this.state, required this.onRetryLive});

  final OnboardingState state;

  /// Re-sends a voice transcript whose extraction failed.
  final VoidCallback onRetryLive;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Newest first, so the list stays anchored to the current question.
    final items = <Widget>[
      for (final line in state.lines)
        _Bubble(text: line.text, fromUser: line.fromUser),
      _Bubble(
        text: questionFor(l10n, state.step, state.draft),
        fromUser: false,
        current: true,
      ),
      if (state.thinking) _Bubble(text: l10n.obThinking, fromUser: false),
      if (state.notice != null)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: InlineMessage.warning(text: noticeText(l10n, state.notice!)),
        ),
      if (state.failedTranscript != null && !state.thinking)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: onRetryLive,
            child: Text(l10n.commonRetry),
          ),
        ),
    ].reversed.toList();

    return ListView(
      reverse: true,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.gutter,
        vertical: AppSpacing.sm,
      ),
      children: items,
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.text,
    required this.fromUser,
    this.current = false,
  });

  final String text;
  final bool fromUser;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Align(
      alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Semantics(
        liveRegion: current,
        child: Container(
          constraints: BoxConstraints(
            maxWidth:
                MediaQuery.sizeOf(context).width * AppSizes.chatBubbleFraction,
          ),
          margin: const EdgeInsets.only(top: AppSpacing.xs),
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: fromUser ? AppColors.paleOrange : AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            text,
            style: current ? textTheme.titleLarge : textTheme.bodyLarge,
          ),
        ),
      ),
    );
  }
}
