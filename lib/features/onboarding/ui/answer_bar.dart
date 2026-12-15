import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/device/device_inputs.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../core/widgets/voice_button.dart';
import '../../../l10n/app_localizations.dart';
import '../../live/data/live_session_repository.dart';
import '../../live/ui/live_entry.dart';
import '../logic/onboarding_controller.dart';
import '../logic/onboarding_draft.dart';
import 'onboarding_texts.dart';

/// Inputs for the current turn: voice, text, choices, skip, and form.
class AnswerBar extends ConsumerStatefulWidget {
  const AnswerBar({super.key, required this.state});

  final OnboardingState state;

  @override
  ConsumerState<AnswerBar> createState() => _AnswerBarState();
}

class _AnswerBarState extends ConsumerState<AnswerBar> {
  final _text = TextEditingController();
  final _textFocus = FocusNode();
  bool _locating = false;
  bool _locationFailed = false;
  GeoPoint? _location;

  OnboardingStep get _step => widget.state.step;

  @override
  void initState() {
    super.initState();
    final draft = widget.state.draft;
    if (_step == OnboardingStep.name) _text.text = draft.fullName;
    if (_step == OnboardingStep.district) _text.text = draft.districtName;
  }

  @override
  void dispose() {
    _text.dispose();
    _textFocus.dispose();
    super.dispose();
  }

  Future<void> _useLocation() async {
    setState(() {
      _locating = true;
      _locationFailed = false;
    });
    final point = await ref.read(locationReaderProvider).current();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _location = point;
      _locationFailed = point == null;
    });
  }

  Future<void> _send() async {
    final controller = ref.read(onboardingControllerProvider.notifier);
    final texts = onboardingTexts(AppLocalizations.of(context));
    final value = _text.text.trim();
    if (value.isEmpty) return;

    switch (_step) {
      case OnboardingStep.name:
        await controller.answerName(value, texts);
      case OnboardingStep.district:
        await controller.answerDistrict(value, texts, location: _location);
      case OnboardingStep.experience || OnboardingStep.skills:
        await controller.answerWithAi(value, texts);
        // Keep the words when the AI failed so nothing has to be retyped.
        if (mounted &&
            ref.read(onboardingControllerProvider).value?.notice == null) {
          _text.clear();
        }
      case OnboardingStep.about:
        await controller.answerAbout(value, texts);
      case OnboardingStep.certification:
        await controller.answerCertification(value, texts);
      case OnboardingStep.consent ||
          OnboardingStep.education ||
          OnboardingStep.summary:
        break;
    }
  }

  /// "Ngobrol dengan AI": the AI consent of this chat first, then the voice
  /// consent, then the voice chat.
  Future<void> _talk() async {
    final controller = ref.read(onboardingControllerProvider.notifier);
    if (!widget.state.consented) {
      final agreed = await _askAiConsent();
      if (!agreed || !mounted) return;
      await controller.recordConsent();
      if (!mounted) return;
    }
    final transcript = await startLiveTalk(context, ref, LiveFeature.profile);
    if (transcript == null || !mounted) return;
    await controller.applyLive(transcript);
  }

  Future<bool> _askAiConsent() async {
    final l10n = AppLocalizations.of(context);
    final agreed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.obQConsent),
        content: Text(l10n.obConsentDetail),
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(onboardingControllerProvider.notifier);
    final texts = onboardingTexts(l10n);
    final draft = widget.state.draft;
    final busy = widget.state.thinking;
    final optional = const {
      OnboardingStep.experience,
      OnboardingStep.about,
      OnboardingStep.education,
      OnboardingStep.certification,
    }.contains(_step);
    final hasTextField =
        _step != OnboardingStep.consent && _step != OnboardingStep.education;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.gutter,
        AppSpacing.xs,
        AppSpacing.gutter,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_step == OnboardingStep.name) ...[
            LiveTalkButton(onPressed: busy ? null : _talk),
            Align(
              child: TextButton(
                onPressed: busy ? null : _textFocus.requestFocus,
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    AppSizes.minTouchTarget,
                    AppSizes.minTouchTarget,
                  ),
                ),
                child: Text(l10n.liveTypeInstead),
              ),
            ),
          ],
          if (_step == OnboardingStep.consent) ...[
            InlineMessage.info(text: l10n.obConsentDetail),
            const SizedBox(height: AppSpacing.sm),
            FilledButton(
              onPressed: () =>
                  controller.acceptConsent(texts, l10n.obConsentAccept),
              child: Text(l10n.obConsentAccept),
            ),
          ],
          if (_step == OnboardingStep.education)
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final level in educationLevels)
                  ActionChip(
                    label: Text(educationLabel(l10n, level)),
                    onPressed: () => controller.answerEducation(
                      level,
                      educationLabel(l10n, level),
                      texts,
                    ),
                  ),
              ],
            ),
          if (_step == OnboardingStep.skills) ...[
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (final skill in draft.skills)
                  InputChip(
                    label: Text(skill.name),
                    deleteButtonTooltipMessage: l10n.obRemove(skill.name),
                    onDeleted: () => controller.edit(
                      draft.copyWith(skills: [...draft.skills]..remove(skill)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (hasTextField) ...[
            TextField(
              controller: _text,
              focusNode: _textFocus,
              enabled: !busy,
              minLines: 1,
              maxLines: 3,
              maxLength:
                  _step == OnboardingStep.name ||
                      _step == OnboardingStep.district ||
                      _step == OnboardingStep.certification
                  ? 120
                  : 1000,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                counterText: '',
                labelText: switch (_step) {
                  OnboardingStep.name => l10n.obNameLabel,
                  OnboardingStep.district => l10n.obDistrictLabel,
                  OnboardingStep.skills => l10n.obAddSkillLabel,
                  _ => l10n.obAnswerLabel,
                },
                suffixIcon: IconButton(
                  tooltip: l10n.obSend,
                  icon: const Icon(Icons.send),
                  onPressed: busy ? null : _send,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            VoiceButton(controller: _text, enabled: !busy),
          ],
          if (_step == OnboardingStep.district) ...[
            const SizedBox(height: AppSpacing.xs),
            if (_location != null || draft.location != null)
              InlineMessage.info(text: l10n.obLocationSaved)
            else
              OutlinedButton.icon(
                onPressed: _locating ? null : _useLocation,
                icon: const Icon(Icons.my_location),
                label: Text(l10n.obUseLocation),
              ),
            if (_locationFailed)
              InlineMessage.warning(text: l10n.obLocationFailed),
          ],
          if (_step == OnboardingStep.skills) ...[
            const SizedBox(height: AppSpacing.xs),
            FilledButton(
              onPressed: busy ? null : () => controller.confirmSkills(texts),
              child: Text(l10n.commonContinue),
            ),
          ],
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: busy ? null : controller.openForm,
                child: Text(l10n.obUseForm),
              ),
              if (optional)
                TextButton(
                  onPressed: busy ? null : () => controller.skip(texts),
                  child: Text(l10n.obSkip),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
