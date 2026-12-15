import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/job_draft.dart';
import '../logic/job_photo_providers.dart';
import '../logic/post_job_controller.dart';

/// Optional job photos (up to [JobDraft.maxPhotos]) in the post and edit
/// forms. New photos are uploaded when the job is saved, not when picked.
class JobPhotoPicker extends ConsumerWidget {
  const JobPhotoPicker({super.key});

  static const _thumb = 96.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final draft = ref.watch(postJobControllerProvider).draft;
    final controller = ref.read(postJobControllerProvider.notifier);
    JobDraft current() => ref.read(postJobControllerProvider).draft;

    Future<void> pick() async {
      final bytes = await ref.read(jobPhotoStorageProvider).pick();
      if (bytes == null) return;
      final now = current();
      if (now.photoCount >= JobDraft.maxPhotos) return;
      controller.edit(now.copyWith(newPhotos: [...now.newPhotos, bytes]));
    }

    Widget thumb(Widget image, VoidCallback onRemove) => SizedBox.square(
      dimension: _thumb,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: image,
          ),
          Align(
            alignment: Alignment.topRight,
            child: IconButton(
              style: IconButton.styleFrom(
                backgroundColor: AppColors.white,
                foregroundColor: AppColors.ink,
              ),
              tooltip: l10n.jobPhotoRemoveOne,
              onPressed: onRemove,
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      ),
    );

    final storage = ref.read(jobPhotoStorageProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (draft.photoCount > 0) ...[
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final path in draft.photoPaths)
                thumb(
                  Image.network(
                    storage.publicUrl(path),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const ColoredBox(color: AppColors.paleOrange),
                  ),
                  () => controller.edit(
                    current().copyWith(
                      photoPaths: [
                        for (final p in current().photoPaths)
                          if (p != path) p,
                      ],
                    ),
                  ),
                ),
              for (final (i, bytes) in draft.newPhotos.indexed)
                thumb(
                  Image.memory(bytes, fit: BoxFit.cover),
                  () => controller.edit(
                    current().copyWith(
                      newPhotos: <Uint8List>[
                        ...current().newPhotos.take(i),
                        ...current().newPhotos.skip(i + 1),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        if (draft.photoCount < JobDraft.maxPhotos)
          OutlinedButton.icon(
            onPressed: pick,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(l10n.jobPhotoAdd),
          ),
      ],
    );
  }
}
