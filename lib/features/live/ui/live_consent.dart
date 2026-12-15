import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';

// shared_preferences is not a dependency, so the answer lives for one app
// launch only.
bool _confirmedThisLaunch = false;

@visibleForTesting
void resetLiveVoiceConsent() => _confirmedThisLaunch = false;

/// Explains that the voice goes to Google Gemini. Asks once per app launch.
/// Returns true when the user may start a voice chat.
Future<bool> confirmLiveVoice(BuildContext context) async {
  if (_confirmedThisLaunch) return true;
  final l10n = AppLocalizations.of(context);
  final agreed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.liveTitle),
      content: Text(l10n.liveVoiceConsentBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.obCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.commonContinue),
        ),
      ],
    ),
  );
  if (agreed != true) return false;
  _confirmedThisLaunch = true;
  return true;
}
