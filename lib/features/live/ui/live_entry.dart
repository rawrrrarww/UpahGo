import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../data/live_session_repository.dart';
import 'live_consent.dart';
import 'live_talk_screen.dart';

/// How entry points open the voice chat; tests replace it with a fake.
final liveTalkLauncherProvider =
    Provider<Future<String?> Function(BuildContext, LiveFeature)>(
      (ref) => openLiveTalk,
    );

/// The once-per-launch "voice goes to Google Gemini" step; tests replace it.
final liveVoiceConsentProvider = Provider<Future<bool> Function(BuildContext)>(
  (ref) => confirmLiveVoice,
);

/// Runs the voice consent, then the voice chat. Call it only after the
/// feature's own AI consent. Returns the transcript, or null when the user
/// declined, left, or said nothing.
Future<String?> startLiveTalk(
  BuildContext context,
  WidgetRef ref,
  LiveFeature feature,
) async {
  final agreed = await ref.read(liveVoiceConsentProvider)(context);
  if (!agreed || !context.mounted) return null;
  final transcript = await ref.read(liveTalkLauncherProvider)(context, feature);
  final text = transcript?.trim() ?? '';
  return text.isEmpty ? null : text;
}

/// The profile AI consent dialog (CV and portfolio). True when accepted.
Future<bool> askProfileAiConsent(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final agreed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.cvAiConsentTitle),
      content: Text(l10n.cvAiConsentBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.trustCancel),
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

/// The feature's own AI consent before a voice chat: skip when [hasConsent]
/// says yes (or fails, which means ask again), otherwise ask and save it.
/// False when the user declined, saving failed (a snackbar says so), or the
/// screen is gone.
Future<bool> ensureProfileAiConsent(
  BuildContext context, {
  required Future<bool> Function() hasConsent,
  required Future<void> Function() giveConsent,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final failed = AppLocalizations.of(context).postFailed;
  var consented = false;
  try {
    consented = await hasConsent();
  } on Object {
    // Unknown: ask again; saving the consent is harmless.
  }
  if (consented) return context.mounted;
  if (!context.mounted || !await askProfileAiConsent(context)) return false;
  try {
    await giveConsent();
  } on Object {
    messenger.showSnackBar(SnackBar(content: Text(failed)));
    return false;
  }
  return context.mounted;
}

/// The large "Ngobrol dengan AI" button.
class LiveTalkButton extends StatelessWidget {
  const LiveTalkButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.mic),
      label: Text(l10n.liveStart),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
      ),
    );
  }
}

/// A 48dp mic icon that opens the voice chat from inside a text field.
class LiveMicIconButton extends StatelessWidget {
  const LiveMicIconButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: AppLocalizations.of(context).liveStart,
      onPressed: onPressed,
      icon: const Icon(Icons.mic),
    );
  }
}
