import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/app_localizations.dart';
import '../../trust/ui/trust_widgets.dart';
import '../data/poster_repository.dart';
import '../logic/poster_providers.dart';

/// "Aktif 5 menit yang lalu"; null when never recorded.
String? lastActiveText(AppLocalizations l10n, DateTime? at, DateTime now) {
  if (at == null) return null;
  final ago = now.difference(at);
  if (ago.inMinutes < 5) return l10n.activeNow;
  if (ago.inHours < 1) return l10n.activeMinutes(ago.inMinutes);
  if (ago.inDays < 1) return l10n.activeHours(ago.inHours);
  return l10n.activeDays(ago.inDays);
}

/// "4,7/5", or a dash when nobody has rated yet.
String posterRatingText(AppLocalizations l10n, double? rating) => rating == null
    ? l10n.posterNoRating
    : l10n.posterRating(rating.toStringAsFixed(1).replaceAll('.', ','));

/// Poster row on the job detail (pattern: a shop row): avatar, bold name,
/// last active and district, a small "Lihat profil" button; below, two
/// stats split by a line: rating and jobs posted.
class PosterCard extends ConsumerWidget {
  const PosterCard({
    super.key,
    required this.userId,
    required this.fallbackName,
  });

  final String userId;
  final String fallbackName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final summary =
        ref.watch(posterSummaryProvider(userId)).value ??
        PosterSummary(name: fallbackName);
    final name = summary.name.isEmpty ? fallbackName : summary.name;
    final muted = AppTypography.body.copyWith(color: AppColors.inkMuted);
    final active = lastActiveText(l10n, summary.lastActive, DateTime.now());

    Widget stat(String value, String label) => Expanded(
      child: Column(
        children: [
          Text(value, style: AppTypography.bodyLarge),
          Text(
            label,
            style: muted,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        children: [
          Row(
            children: [
              UserAvatar(url: summary.avatarUrl, size: AppSizes.posterAvatar),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTypography.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (active != null) Text(active, style: muted),
                    if (summary.district case final String district
                        when district.isNotEmpty)
                      Text(district, style: muted),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, AppSizes.smallButton),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  foregroundColor: AppColors.orangeText,
                  side: const BorderSide(color: AppColors.burntOrange),
                  textStyle: AppTypography.label,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
                onPressed: () => showPosterProfileSheet(
                  context,
                  userId: userId,
                  name: name,
                  district: summary.district,
                  avatarUrl: summary.avatarUrl,
                ),
                child: Text(l10n.posterViewProfile),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          IntrinsicHeight(
            child: Row(
              children: [
                stat(
                  posterRatingText(l10n, summary.rating),
                  l10n.posterRatingLabel,
                ),
                const VerticalDivider(color: AppColors.border),
                stat('${summary.jobsPosted}', l10n.posterJobsLabel),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Profil X": avatar with name and district, then their reviews.
Future<void> showPosterProfileSheet(
  BuildContext context, {
  required String userId,
  required String name,
  String? district,
  String? avatarUrl,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.posterProfileTitle(name), style: AppTypography.title),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                UserAvatar(url: avatarUrl, size: AppSizes.posterAvatar),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: AppTypography.titleSmall),
                      if (district != null && district.isNotEmpty)
                        Text(
                          district,
                          style: AppTypography.body.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            Text(l10n.posterReviews, style: AppTypography.titleSmall),
            Expanded(child: ReviewList(userId: userId)),
          ],
        ),
      ),
    );
  },
);
