import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/formats.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../../portfolio/data/portfolio_repository.dart';
import '../logic/cv_builder.dart';

/// Displays one CV experience along with its verified badge, description,
/// and portfolio photos (Task 5).
class ExperiencePortfolioTile extends StatelessWidget {
  const ExperiencePortfolioTile({
    super.key,
    required this.experience,
    this.onRemove,
  });

  final CvExperience experience;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final meta = [
      if (experience.months != null) l10n.obMonths(experience.months!),
      if (experience.verified) l10n.portfolioVerified,
      if (experience.photoPaths.isNotEmpty)
        l10n.portfolioPhotos(experience.photoPaths.length),
    ].join(dotSep);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.xxs),
                child: Icon(
                  Icons.history,
                  size: AppSizes.rowIcon,
                  color: AppColors.inkMutedOnTint,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(experience.title, style: textTheme.titleSmall),
                    if (meta.isNotEmpty)
                      Row(
                        children: [
                          if (experience.verified) ...[
                            const Icon(
                              Icons.verified,
                              size: AppSizes.rowIcon,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: AppSpacing.xxs),
                          ],
                          Expanded(
                            child: Text(meta, style: textTheme.bodyMedium),
                          ),
                        ],
                      ),
                    if (experience.description.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xxs),
                        child: Text(
                          experience.description,
                          style: textTheme.bodyMedium,
                        ),
                      ),
                  ],
                ),
              ),
              if (onRemove != null)
                IconButton(
                  tooltip: l10n.obRemove(experience.title),
                  icon: const Icon(Icons.close),
                  onPressed: onRemove,
                ),
            ],
          ),
          if (experience.photoPaths.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.xs,
                left: AppSpacing.lg,
              ),
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final path in experience.photoPaths.take(4))
                    _PortfolioPhotoThumb(path: path, title: experience.title),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PortfolioPhotoThumb extends ConsumerWidget {
  const _PortfolioPhotoThumb({required this.path, required this.title});

  final String path;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = ref.watch(portfolioPhotoProvider(path));
    return photo.when(
      loading: () => const SizedBox(
        width: AppSizes.minTouchTarget,
        height: AppSizes.minTouchTarget,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.paleOrange,
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
          ),
          child: Center(
            child: Icon(
              Icons.photo_outlined,
              size: AppSizes.rowIcon,
              color: AppColors.orangeText,
            ),
          ),
        ),
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (bytes) {
        if (bytes == null) return const SizedBox.shrink();
        return Semantics(
          button: true,
          label: title,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => Dialog(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadius.lg),
                      ),
                      child: Image.memory(bytes, fit: BoxFit.contain),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          MaterialLocalizations.of(context).closeButtonLabel,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Image.memory(
                bytes,
                width: AppSizes.minTouchTarget,
                height: AppSizes.minTouchTarget,
                fit: BoxFit.cover,
              ),
            ),
          ),
        );
      },
    );
  }
}
