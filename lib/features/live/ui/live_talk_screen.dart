import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../data/live_session_repository.dart';
import '../logic/live_controller.dart';

/// Opens the voice chat. Returns the transcript when the user taps "Selesai"
/// or keeps what was heard after a drop, or null when they leave or choose
/// to type instead.
Future<String?> openLiveTalk(BuildContext context, LiveFeature feature) {
  return Navigator.of(context).push<String>(
    MaterialPageRoute(builder: (_) => LiveTalkScreen(feature: feature)),
  );
}

/// The shared Gemini Live voice screen (spec 5.3): AI caption, a pulsing mic
/// circle with its status, the user's last words, and the way out.
class LiveTalkScreen extends ConsumerStatefulWidget {
  const LiveTalkScreen({super.key, required this.feature});

  final LiveFeature feature;

  @override
  ConsumerState<LiveTalkScreen> createState() => _LiveTalkScreenState();
}

class _LiveTalkScreenState extends ConsumerState<LiveTalkScreen> {
  // Set once the screen has decided to pop, so nothing pops twice.
  bool _leaving = false;
  bool _nothingHeard = false;

  LiveController get _controller =>
      ref.read(liveControllerProvider(widget.feature).notifier);

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) _controller.start();
    });
  }

  Future<void> _done() async {
    if (_leaving) return;
    final state = ref.read(liveControllerProvider(widget.feature));
    if (state.userCaption.isEmpty) {
      setState(() => _nothingHeard = true);
      return;
    }
    await _finishAndPop();
  }

  /// Also reached when the time limit finishes the session by itself;
  /// finish() is memoized, so both paths share one result.
  Future<void> _finishAndPop() async {
    if (_leaving) return;
    _leaving = true;
    final transcript = await _controller.finish();
    if (mounted) Navigator.of(context).pop(transcript);
  }

  /// After a dropped session: pops with what was heard so far.
  void _useHeard(String transcript) {
    if (_leaving) return;
    _leaving = true;
    Navigator.of(context).pop(transcript);
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    await _controller.cancel();
    if (mounted) Navigator.of(context).pop();
  }

  String _failureText(AppLocalizations l10n, LiveFailure failure) {
    return switch (failure) {
      LiveFailure.micDenied => l10n.liveMicDenied,
      LiveFailure.dailyLimit => l10n.liveDailyLimit,
      LiveFailure.consentRequired ||
      LiveFailure.unavailable => l10n.liveUnavailable,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = liveControllerProvider(widget.feature);
    ref.listen(provider, (previous, next) {
      if (next.phase == LivePhase.finishing) _finishAndPop();
      if (next.userCaption != previous?.userCaption && _nothingHeard) {
        setState(() => _nothingHeard = false);
      }
    });
    final state = ref.watch(provider);
    final failed = state.phase == LivePhase.failed;
    final theme = Theme.of(context);

    final status = switch (state.phase) {
      LivePhase.connecting || LivePhase.finishing => l10n.liveConnecting,
      LivePhase.listening => l10n.liveListening,
      LivePhase.aiSpeaking => l10n.liveAiSpeaking,
      LivePhase.failed => '',
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const Icon(Icons.arrow_back),
            onPressed: _leave,
          ),
          title: Text(l10n.liveTitle),
        ),
        body: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.gutter,
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          child: Text(
                            state.aiCaption,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall,
                          ),
                        ),
                      ),
                    ),
                    if (failed)
                      InlineMessage.warning(
                        text: _failureText(
                          l10n,
                          state.failure ?? LiveFailure.unavailable,
                        ),
                      )
                    else ...[
                      _PulsingMic(
                        active:
                            state.phase == LivePhase.listening ||
                            state.phase == LivePhase.aiSpeaking,
                        speaking: state.phase == LivePhase.aiSpeaking,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          status,
                          style: theme.textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: Text(
                        state.userCaption.isEmpty
                            ? ''
                            : l10n.liveYouSaid(state.userCaption),
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                    if (_nothingHeard) ...[
                      const SizedBox(height: AppSpacing.xs),
                      InlineMessage.warning(text: l10n.liveNothingHeard),
                    ],
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            ),
            BottomActionArea(
              children: [
                if (failed && state.hasUserSpeech) ...[
                  // Keep what was said before the drop (spec 5.3).
                  FilledButton(
                    onPressed: () => _useHeard(state.transcript),
                    child: Text(l10n.liveUseHeard),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextButton(
                    onPressed: _leave,
                    child: Text(l10n.liveTypeInstead),
                  ),
                ] else if (failed)
                  FilledButton(
                    onPressed: _leave,
                    child: Text(l10n.liveTypeInstead),
                  )
                else ...[
                  FilledButton(onPressed: _done, child: Text(l10n.liveDone)),
                  const SizedBox(height: AppSpacing.xs),
                  TextButton(
                    onPressed: _leave,
                    child: Text(l10n.liveTypeInstead),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The 72dp mic circle with a soft ring that breathes while the call is live.
/// With "remove animations" on, the ring stays still.
class _PulsingMic extends StatefulWidget {
  const _PulsingMic({required this.active, required this.speaking});

  final bool active;
  final bool speaking;

  @override
  State<_PulsingMic> createState() => _PulsingMicState();
}

class _PulsingMicState extends State<_PulsingMic>
    with SingleTickerProviderStateMixin {
  static const _ringScale = 1.6;

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_PulsingMic oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final animate = widget.active && !MediaQuery.of(context).disableAnimations;
    if (animate && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!animate && _pulse.isAnimating) {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: AppSizes.voiceButton * _ringScale,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (widget.active)
              ScaleTransition(
                scale: Tween<double>(begin: 1, end: _ringScale).animate(
                  CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
                ),
                child: const SizedBox.square(
                  dimension: AppSizes.voiceButton,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.softOrange,
                    ),
                  ),
                ),
              ),
            SizedBox.square(
              dimension: AppSizes.voiceButton,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.burntOrange,
                ),
                child: Icon(
                  widget.speaking ? Icons.volume_up : Icons.mic,
                  size: AppSizes.rowIcon + AppSpacing.xs,
                  color: AppColors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
