import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/device/device_inputs.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/onboarding_controller.dart';
import '../logic/onboarding_draft.dart';
import 'onboarding_texts.dart';

/// Every field, editable, before saving. Also the "Isi lewat formulir" path.
class ProfileSummary extends ConsumerStatefulWidget {
  const ProfileSummary({
    super.key,
    required this.state,
    this.onSaved,
    this.header,
  });

  final VoidCallback? onSaved;

  /// Shown above the form, e.g. my photo when editing from Profil.
  final Widget? header;

  final OnboardingState state;

  @override
  ConsumerState<ProfileSummary> createState() => _ProfileSummaryState();
}

class _ProfileSummaryState extends ConsumerState<ProfileSummary> {
  late final _name = TextEditingController(text: _draft.fullName);
  late final _district = TextEditingController(text: _draft.districtName);
  late final _about = TextEditingController(text: _draft.about);
  final _skill = TextEditingController();
  bool _locationFailed = false;

  OnboardingDraft get _draft => widget.state.draft;

  OnboardingController get _controller =>
      ref.read(onboardingControllerProvider.notifier);

  @override
  void dispose() {
    _name.dispose();
    _district.dispose();
    _about.dispose();
    _skill.dispose();
    super.dispose();
  }

  void _addSkill() {
    _controller.edit(_draft.addSkills([DraftSkill(_skill.text)]));
    _skill.clear();
  }

  Future<void> _useLocation() async {
    final point = await ref.read(locationReaderProvider).current();
    if (!mounted) return;
    setState(() => _locationFailed = point == null);
    if (point != null) _controller.edit(_draft.copyWith(location: point));
  }

  Future<void> _addExperience() async {
    final result = await showDialog<DraftExperience>(
      context: context,
      builder: (_) => const _ExperienceDialog(),
    );
    if (result != null) {
      _controller.edit(
        _draft.copyWith(experiences: [..._draft.experiences, result]),
      );
    }
  }

  Future<void> _addCertification() async {
    final result = await showDialog<DraftExperience>(
      context: context,
      builder: (_) => const _ExperienceDialog(certification: true),
    );
    if (result != null) {
      _controller.edit(
        _draft.copyWith(
          certifications: [..._draft.certifications, result.title],
        ),
      );
    }
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xs),
    child: Text(text, style: Theme.of(context).textTheme.titleLarge),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final draft = _draft;

    return Column(
      children: [
        Expanded(
          // Built eagerly: a form this short must not drop off-screen fields.
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?widget.header,
                Text(
                  l10n.obSummaryTitle,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  key: const Key('summaryName'),
                  controller: _name,
                  decoration: InputDecoration(labelText: l10n.obSummaryName),
                  onChanged: (v) =>
                      _controller.edit(_draft.copyWith(fullName: v)),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  key: const Key('summaryDistrict'),
                  controller: _district,
                  decoration: InputDecoration(labelText: l10n.obDistrictLabel),
                  onChanged: (v) =>
                      _controller.edit(_draft.copyWith(districtName: v)),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (draft.location != null)
                  InlineMessage.info(text: l10n.obLocationSaved)
                else
                  OutlinedButton.icon(
                    onPressed: _useLocation,
                    icon: const Icon(Icons.my_location),
                    label: Text(l10n.obUseLocation),
                  ),
                if (_locationFailed)
                  InlineMessage.warning(text: l10n.obLocationFailed),
                _heading(l10n.obSummarySkills),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    for (final skill in draft.skills)
                      InputChip(
                        label: Text(skill.name),
                        deleteButtonTooltipMessage: l10n.obRemove(skill.name),
                        onDeleted: () async {
                          final sure = await confirmAction(
                            context,
                            title: l10n.removeConfirmTitle(skill.name),
                            body: l10n.removeSkillBody,
                            confirm: l10n.removeConfirm,
                            cancel: l10n.trustCancel,
                            destructive: true,
                          );
                          if (!sure) return;
                          _controller.edit(
                            _draft.copyWith(
                              skills: [..._draft.skills]..remove(skill),
                            ),
                          );
                        },
                      ),
                  ],
                ),
                TextField(
                  key: const Key('summarySkill'),
                  controller: _skill,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addSkill(),
                  decoration: InputDecoration(
                    labelText: l10n.obAddSkillLabel,
                    suffixIcon: IconButton(
                      tooltip: l10n.obAdd,
                      icon: const Icon(Icons.add),
                      onPressed: _addSkill,
                    ),
                  ),
                ),
                _heading(l10n.obSummaryExperiences),
                if (draft.experiences.isEmpty) Text(l10n.obSummaryNoExperience),
                for (final experience in draft.experiences)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(experience.title),
                    subtitle: experience.durationMonths == null
                        ? null
                        : Text(l10n.obMonths(experience.durationMonths!)),
                    trailing: IconButton(
                      tooltip: l10n.obRemove(experience.title),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final sure = await confirmAction(
                          context,
                          title: l10n.removeConfirmTitle(experience.title),
                          body: l10n.removeExperienceBody,
                          confirm: l10n.removeConfirm,
                          cancel: l10n.trustCancel,
                          destructive: true,
                        );
                        if (!sure) return;
                        _controller.edit(
                          _draft.copyWith(
                            experiences: [..._draft.experiences]
                              ..remove(experience),
                          ),
                        );
                      },
                    ),
                  ),
                TextButton.icon(
                  onPressed: _addExperience,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.obAddExperience),
                ),
                _heading(l10n.obSummaryAbout),
                TextField(
                  controller: _about,
                  minLines: 2,
                  maxLines: 5,
                  maxLength: 2000,
                  decoration: const InputDecoration(counterText: ''),
                  onChanged: (v) => _controller.edit(_draft.copyWith(about: v)),
                ),
                _heading(l10n.obSummaryEducation),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    for (final level in educationLevels)
                      ChoiceChip(
                        label: Text(educationLabel(l10n, level)),
                        selected: draft.educationLevel == level,
                        onSelected: (_) => _controller.edit(
                          draft.copyWith(educationLevel: level),
                        ),
                      ),
                  ],
                ),
                _heading(l10n.obSummaryCertifications),
                for (final name in draft.certifications)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(name),
                    trailing: IconButton(
                      tooltip: l10n.obRemove(name),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final sure = await confirmAction(
                          context,
                          title: l10n.removeConfirmTitle(name),
                          body: l10n.removeCertificationBody,
                          confirm: l10n.removeConfirm,
                          cancel: l10n.trustCancel,
                          destructive: true,
                        );
                        if (!sure) return;
                        _controller.edit(
                          _draft.copyWith(
                            certifications: [..._draft.certifications]
                              ..remove(name),
                          ),
                        );
                      },
                    ),
                  ),
                TextButton.icon(
                  onPressed: _addCertification,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.obAddCertification),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
        ),
        BottomActionArea(
          children: [
            if (widget.state.notice != null) ...[
              InlineMessage.error(text: noticeText(l10n, widget.state.notice!)),
            ] else if (!draft.isComplete) ...[
              InlineMessage.info(text: l10n.obIncomplete),
            ],
            BusyFilledButton(
              label: l10n.obSave,
              busyLabel: l10n.commonLoading,
              busy: widget.state.saving,
              onPressed: draft.isComplete
                  ? () async {
                      final saved = await _controller.save();
                      if (saved && mounted) widget.onSaved?.call();
                    }
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}

/// Small form for one experience, or just a name for a certificate.
class _ExperienceDialog extends StatefulWidget {
  const _ExperienceDialog({this.certification = false});

  final bool certification;

  @override
  State<_ExperienceDialog> createState() => _ExperienceDialogState();
}

class _ExperienceDialogState extends State<_ExperienceDialog> {
  final _title = TextEditingController();
  final _months = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _months.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final months = int.tryParse(_months.text);
    Navigator.of(context).pop(
      DraftExperience(
        title: title,
        durationMonths: months == null || months > 720 ? null : months,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(
        widget.certification ? l10n.obAddCertification : l10n.obAddExperience,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _title,
            autofocus: true,
            maxLength: 120,
            decoration: InputDecoration(
              counterText: '',
              labelText: widget.certification
                  ? l10n.obSummaryCertifications
                  : l10n.obExperienceTitle,
            ),
          ),
          if (!widget.certification) ...[
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _months,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: l10n.obExperienceMonths),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.obCancel),
        ),
        TextButton(onPressed: _submit, child: Text(l10n.obAdd)),
      ],
    );
  }
}
