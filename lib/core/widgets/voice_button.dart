import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../device/device_inputs.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'flow_widgets.dart';

/// The 72dp "Bicara" button. Dictated words are appended to
/// [controller] so they can be checked and edited before sending.
///
/// While listening it shows a level meter so the user can see their voice is
/// being picked up, and the running transcript lands in [controller] live.
class VoiceButton extends ConsumerStatefulWidget {
  const VoiceButton({
    super.key,
    required this.controller,
    this.enabled = true,
    this.compact = false,
    this.color,
  });

  final TextEditingController controller;
  final bool enabled;

  /// A 48dp mic icon for tight rows (chat input) instead of the big button.
  final bool compact;

  /// Icon color for the compact button (e.g. gray inside a white pill).
  final Color? color;

  @override
  ConsumerState<VoiceButton> createState() => _VoiceButtonState();
}

class _VoiceButtonState extends ConsumerState<VoiceButton> {
  late final SpeechInput _speech = ref.read(speechInputProvider);
  bool _listening = false;
  bool _failed = false;
  // Microphone loudness 0..1, drives the bars.
  double _level = 0;

  @override
  void dispose() {
    if (_listening) _speech.stop();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_listening) {
      await _speech.stop();
      return;
    }
    final before = widget.controller.text.trim();
    setState(() {
      _listening = true;
      _failed = false;
      _level = 0;
    });
    final started = await _speech.start(
      onWords: (words) {
        if (!mounted) return;
        widget.controller.text = before.isEmpty ? words : '$before $words';
      },
      onLevel: (level) {
        if (mounted) setState(() => _level = level);
      },
      onDone: () {
        if (mounted) {
          setState(() {
            _listening = false;
            _level = 0;
          });
        }
      },
    );
    if (!started && mounted) {
      setState(() {
        _listening = false;
        _failed = true;
      });
      // The compact icon has no room for the inline warning.
      if (widget.compact) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).obSpeechUnavailable),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = _listening ? l10n.obStopSpeaking : l10n.obSpeak;
    if (widget.compact) {
      return IconButton(
        tooltip: _failed ? l10n.obSpeechUnavailable : label,
        onPressed: widget.enabled ? _toggle : null,
        color: widget.color,
        icon: Icon(_listening ? Icons.stop : Icons.mic),
      );
    }
    return Column(
      children: [
        IconButton.filled(
          tooltip: label,
          iconSize: AppSizes.rowIcon + AppSpacing.xs,
          constraints: const BoxConstraints.tightFor(
            width: AppSizes.voiceButton,
            height: AppSizes.voiceButton,
          ),
          // The app-wide icon color is ink; this one sits on orange.
          color: Theme.of(context).colorScheme.onPrimary,
          onPressed: widget.enabled ? _toggle : null,
          icon: Icon(_listening ? Icons.stop : Icons.mic),
        ),
        const SizedBox(height: AppSpacing.xxs),
        // Live meter: five bars that grow with the microphone level, so a
        // silent mic is visibly different from a working one.
        _LevelBars(level: _level, active: _listening),
        ExcludeSemantics(
          child: Text(label, style: Theme.of(context).textTheme.labelMedium),
        ),
        if (_failed) InlineMessage.warning(text: l10n.obSpeechUnavailable),
      ],
    );
  }
}

/// Five bars mirroring the microphone level. Idle shows flat stubs.
class _LevelBars extends StatelessWidget {
  const _LevelBars({required this.level, required this.active});

  final double level;
  final bool active;

  static const _barCount = 5;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: active ? 'Mendengarkan' : null,
      child: SizedBox(
        height: 20,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < _barCount; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                width: 4,
                height: active ? _barHeight(i) : 3,
                decoration: BoxDecoration(
                  color: active ? AppColors.brandOrange : AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Bars grow toward the middle so the shape reads as a level meter.
  double _barHeight(int i) {
    final center = (_barCount - 1) / 2;
    final distance = (i - center).abs() / center; // 0 at center, 1 at edges
    final weight = 1 - distance * 0.55;
    final h = 4 + level * 16 * weight;
    return h.clamp(3.0, 20.0);
  }
}
