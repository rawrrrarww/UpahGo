import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/device/device_inputs.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/job_categories.dart';
import '../logic/job_draft.dart';
import '../logic/post_job_controller.dart';
import 'job_labels.dart';
import 'map_picker_screen.dart';
import 'wage_widgets.dart';

/// The input for one job field, used both when asking and in the preview.
class JobFieldInput extends ConsumerStatefulWidget {
  const JobFieldInput({super.key, required this.field});

  final JobField field;

  @override
  ConsumerState<JobFieldInput> createState() => _JobFieldInputState();
}

class _JobFieldInputState extends ConsumerState<JobFieldInput> {
  // Built in initState: controllers a field never shows would otherwise be
  // created lazily during dispose, when ref can no longer be read.
  late final TextEditingController _title;
  late final TextEditingController _district;
  late final TextEditingController _address;
  late final TextEditingController _tasks;
  late final TextEditingController _workers;
  late final TextEditingController _wage;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(postJobControllerProvider).draft;
    _title = TextEditingController(text: draft.title);
    _district = TextEditingController(text: draft.district);
    _address = TextEditingController(text: draft.address);
    _tasks = TextEditingController(text: draft.responsibilities.join('\n'));
    _workers = TextEditingController(text: draft.workers?.toString() ?? '');
    _wage = TextEditingController(text: draft.wage?.toString() ?? '');
  }

  @override
  void dispose() {
    for (final c in [_title, _district, _address, _tasks, _workers, _wage]) {
      c.dispose();
    }
    super.dispose();
  }

  JobDraft get _draft => ref.read(postJobControllerProvider).draft;

  void _edit(JobDraft draft) =>
      ref.read(postJobControllerProvider.notifier).edit(draft);

  Future<void> _pickDate({required bool start}) async {
    final now = ref.read(clockProvider)();
    final today = DateTime(now.year, now.month, now.day);
    final current = start ? _draft.startDate : _draft.endDate;
    final first = start ? today : _draft.startDate ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: current != null && !current.isBefore(first)
          ? current
          : first,
      firstDate: first,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked == null) return;
    _edit(
      start
          ? _draft.copyWith(
              startDate: picked,
              endDate:
                  _draft.endDate == null || _draft.endDate!.isBefore(picked)
                  ? picked
                  : null,
            )
          : _draft.copyWith(endDate: picked),
    );
  }

  Future<void> _pickTime({required bool start}) async {
    final current = start ? _draft.startMinutes : _draft.endMinutes;
    final minutes = current ?? (start ? 8 * 60 : 16 * 60);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    final value = picked.hour * 60 + picked.minute;
    _edit(
      start
          ? _draft.copyWith(startMinutes: value)
          : _draft.copyWith(endMinutes: value),
    );
  }

  Widget _pickRow(String label, String? value, VoidCallback onTap) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: OutlinedButton(
        onPressed: onTap,
        child: Text('$label: ${value ?? l10n.fieldChoose}'),
      ),
    );
  }

  Widget _number(
    TextEditingController controller,
    String label,
    void Function(int?) onValue, {
    String? prefix,
    String? helper,
    required int maxDigits,
  }) => TextField(
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(maxDigits),
    ],
    decoration: InputDecoration(
      labelText: label,
      prefixText: prefix,
      helperText: helper,
    ),
    onChanged: (v) => onValue(int.tryParse(v)),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final draft = ref.watch(postJobControllerProvider).draft;

    switch (widget.field) {
      case JobField.title:
        return TextField(
          key: const Key('jobTitle'),
          controller: _title,
          maxLength: 120,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            counterText: '',
            labelText: l10n.fieldTitle,
          ),
          onChanged: (v) => _edit(_draft.copyWith(title: v)),
        );
      case JobField.category:
        // One dropdown instead of 16 chips: clean, and green ones keep the
        // leaf so the Hijau choice stays visible.
        return DropdownButtonFormField<JobCategory>(
          key: const Key('jobCategory'),
          initialValue: draft.category,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.fieldCategory),
          hint: Text(l10n.fieldChoose),
          items: [
            for (final category in JobCategory.values)
              DropdownMenuItem(
                value: category,
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        categoryLabel(l10n, category),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (category.isGreen) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Icon(
                        Icons.eco,
                        size: AppSizes.factIcon,
                        color: AppColors.success,
                        semanticLabel: l10n.greenLabel,
                      ),
                    ],
                  ],
                ),
              ),
          ],
          onChanged: (category) {
            if (category != null) _edit(_draft.copyWith(category: category));
          },
        );
      case JobField.workMode:
        return Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final mode in WorkMode.values)
              ChoiceChip(
                label: Text(workModeLabel(l10n, mode)),
                selected: draft.workMode == mode,
                onSelected: (_) => _edit(_draft.copyWith(workMode: mode)),
              ),
          ],
        );
      case JobField.location:
        // Online work has no place to go: the district is enough.
        final online = draft.workMode == WorkMode.online;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (online) ...[
              InlineMessage.info(text: l10n.workModeOnlineNote),
              const SizedBox(height: AppSpacing.sm),
            ] else
              TextField(
                key: const Key('jobAddress'),
                controller: _address,
                maxLength: 300,
                decoration: InputDecoration(
                  counterText: '',
                  labelText: l10n.fieldAddress,
                ),
                onChanged: (v) => _edit(_draft.copyWith(address: v)),
              ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              key: const Key('jobDistrict'),
              controller: _district,
              maxLength: 120,
              decoration: InputDecoration(
                counterText: '',
                labelText: l10n.fieldDistrict,
              ),
              onChanged: (v) => _edit(_draft.copyWith(district: v)),
            ),
            if (!online) ...[
              const SizedBox(height: AppSpacing.sm),
              if (draft.point != null) ...[
                InlineMessage.info(text: l10n.obLocationSaved),
                const SizedBox(height: AppSpacing.xs),
              ],
              // PRD F-AI-07: the point is set on a map, which also offers
              // "Pilih lokasi saat ini".
              OutlinedButton.icon(
                onPressed: () async {
                  final point = await Navigator.push<GeoPoint>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MapPickerScreen(initial: _draft.point),
                    ),
                  );
                  if (point != null) _edit(_draft.copyWith(point: point));
                },
                icon: const Icon(Icons.map_outlined),
                label: Text(l10n.mapPick),
              ),
            ],
          ],
        );
      case JobField.workers:
        return _number(
          _workers,
          l10n.fieldWorkers,
          (v) => _edit(_draft.copyWith(workers: v, clearWorkers: v == null)),
          maxDigits: 3,
        );
      case JobField.responsibilities:
        return TextField(
          key: const Key('jobTasks'),
          controller: _tasks,
          minLines: 2,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: l10n.fieldResponsibilities),
          onChanged: (v) => _edit(
            _draft.copyWith(
              responsibilities: [
                for (final line in v.split('\n'))
                  if (line.trim().isNotEmpty) line.trim(),
              ],
            ),
          ),
        );
      case JobField.jobType:
        return Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final type in JobType.values)
              ChoiceChip(
                label: Text(
                  type == JobType.daily
                      ? l10n.jobTypeDaily
                      : l10n.jobTypeContract,
                ),
                selected: draft.jobType == type,
                onSelected: (_) => _edit(_draft.copyWith(jobType: type)),
              ),
          ],
        );
      case JobField.dates:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _pickRow(
              l10n.fieldStartDate,
              draft.startDate == null ? null : formatDate(draft.startDate!),
              () => _pickDate(start: true),
            ),
            _pickRow(
              l10n.fieldEndDate,
              draft.endDate == null ? null : formatDate(draft.endDate!),
              () => _pickDate(start: false),
            ),
          ],
        );
      case JobField.hours:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _pickRow(
              l10n.fieldStartTime,
              draft.startMinutes == null
                  ? null
                  : formatMinutes(draft.startMinutes!),
              () => _pickTime(start: true),
            ),
            _pickRow(
              l10n.fieldEndTime,
              draft.endMinutes == null
                  ? null
                  : formatMinutes(draft.endMinutes!),
              () => _pickTime(start: false),
            ),
          ],
        );
      case JobField.wage:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _number(
              _wage,
              l10n.fieldWage,
              (v) => _edit(_draft.copyWith(wage: v, clearWage: v == null)),
              prefix: 'Rp ',
              helper: draft.total == null
                  ? null
                  : l10n.postTotal(formatRupiah(draft.total!)),
              maxDigits: 9,
            ),
            // F-AI-06: fair range, only once the region has enough data.
            WageRangeHint(
              categorySlug: draft.category?.slug,
              district: draft.district,
            ),
          ],
        );
    }
  }
}
