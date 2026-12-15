import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/async_views.dart';
import '../../../l10n/app_localizations.dart';
import '../../applications/logic/applications_providers.dart';
import '../../trust/logic/trust_models.dart';
import '../../trust/logic/trust_providers.dart';
import '../../trust/ui/trust_widgets.dart';
import '../logic/profile_providers.dart';

/// "Ulasan saya": my rating at a glance, then the reviews people gave me
/// ("Untukku") and the ones I wrote ("Dariku"). A review I wrote shows
/// here at once; others see it once both sides reviewed, or after 7 days
/// (PRD 7.6).
class MyReviewsScreen extends ConsumerWidget {
  const MyReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final me = ref.watch(applicationsRepositoryProvider).userId;
    final stats = ref.watch(myProfileStatsProvider).value;
    final rating = stats?.ratingAvg;
    final count = stats?.ratingCount ?? 0;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.myReviews)),
        body: Column(
          children: [
            // Big score on the left, stars and count beside it.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.gutter,
                AppSpacing.xs,
                AppSpacing.gutter,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  Text(
                    rating == null || count == 0
                        ? '-'
                        : rating.toStringAsFixed(1).replaceAll('.', ','),
                    style: AppTypography.display.copyWith(fontSize: 40),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            for (var i = 1; i <= 5; i++)
                              Icon(
                                i <= (rating ?? 0).round()
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: AppSizes.factIcon,
                                color: i <= (rating ?? 0).round()
                                    ? AppColors.brightOrange
                                    : AppColors.border,
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          count == 0
                              ? l10n.profileNoReviews
                              : l10n.reviewsCount(count),
                          style: AppTypography.body.copyWith(
                            color: AppColors.inkMutedOnTint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            TabBar(
              tabs: [
                Tab(text: l10n.reviewsForMe),
                Tab(text: l10n.reviewsByMe),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.gutter,
                    ),
                    child: ReviewList(userId: me),
                  ),
                  const _ByMeList(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reviews I wrote, with a note on the ones not shown to others yet.
class _ByMeList extends ConsumerWidget {
  const _ByMeList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return AsyncBody<List<ReviewItem>>(
      value: ref.watch(reviewsByMeProvider),
      onRetry: () => ref.invalidate(reviewsByMeProvider),
      builder: (list) => list.isEmpty
          ? EmptyState(
              icon: Icons.rate_review_outlined,
              text: l10n.reviewsByMeEmpty,
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.gutter,
              ),
              itemCount: list.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, i) => ReviewTile(review: list[i]),
            ),
    );
  }
}
