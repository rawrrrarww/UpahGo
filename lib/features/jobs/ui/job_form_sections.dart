import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/job_draft.dart';
import '../logic/post_job_controller.dart';
import 'job_field_input.dart';
import 'job_photo_picker.dart';

/// Every job field in four titled cards (Pekerjaan, Tempat dan waktu,
/// Pekerja dan upah, Tugas dan syarat). Shared by "Posting lowongan" and
/// "Ubah lowongan", so both look the same. Reads and edits the draft in
/// [postJobControllerProvider].
class JobFormSections extends ConsumerWidget {
  const JobFormSections({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(postJobControllerProvider.notifier);
    final draft = ref.read(postJobControllerProvider).draft;
    Widget field(JobField f) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: JobFieldInput(key: ValueKey(f), field: f),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FormSection(
          icon: Icons.work_outline,
          title: l10n.postSectionJob,
          children: [
            field(JobField.title),
            field(JobField.category),
            field(JobField.jobType),
            const SizedBox(height: AppSpacing.sm),
            const JobPhotoPicker(),
          ],
        ),
        _FormSection(
          icon: Icons.place_outlined,
          title: l10n.postSectionPlaceTime,
          children: [
            field(JobField.workMode),
            field(JobField.location),
            field(JobField.dates),
            field(JobField.hours),
          ],
        ),
        _FormSection(
          icon: Icons.payments_outlined,
          title: l10n.postSectionWage,
          children: [field(JobField.workers), field(JobField.wage)],
        ),
        _FormSection(
          icon: Icons.checklist,
          title: l10n.postSectionDetail,
          children: [
            field(JobField.responsibilities),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              initialValue: draft.description,
              maxLines: 3,
              decoration: InputDecoration(labelText: l10n.fieldDescription),
              onChanged: (v) => controller.edit(
                ref
                    .read(postJobControllerProvider)
                    .draft
                    .copyWith(description: v),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              initialValue: draft.qualifications.join('\n'),
              maxLines: 3,
              decoration: InputDecoration(labelText: l10n.fieldQualifications),
              onChanged: (v) => controller.edit(
                ref
                    .read(postJobControllerProvider)
                    .draft
                    .copyWith(
                      qualifications: [
                        for (final line in v.split('\n'))
                          if (line.trim().isNotEmpty) line.trim(),
                      ],
                    ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A white card holding one group of form fields under an icon and title.
class _FormSection extends StatelessWidget {
  const _FormSection({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(top: AppSpacing.md),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: AppSizes.rowIcon, color: AppColors.orangeText),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(title, style: AppTypography.title)),
            ],
          ),
          ...children,
        ],
      ),
    ),
  );
}
