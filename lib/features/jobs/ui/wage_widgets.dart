import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/formats.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../data/wage_repository.dart';

/// Shown under the wage field while posting (F-AI-06). Nothing appears until
/// the region has enough finished jobs.
class WageRangeHint extends ConsumerWidget {
  const WageRangeHint({
    super.key,
    required this.categorySlug,
    required this.district,
  });

  final String? categorySlug;
  final String district;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final range = ref
        .watch(wageRangeProvider((categorySlug ?? '', district)))
        .value;
    if (range == null) return const SizedBox.shrink();
    return InlineMessage.info(
      text: l10n.wageRangeHint(
        formatRupiah(range.p25),
        formatRupiah(range.p75),
        formatRupiah(range.median),
        range.sampleSize,
      ),
    );
  }
}

/// "Di bawah kisaran" / "Wajar" / "Di atas kisaran" on the job detail, with
/// the basis of the numbers (PRD: sumber dan dasar perhitungan terlihat).
class WageLevelLabel extends ConsumerWidget {
  const WageLevelLabel({
    super.key,
    required this.categorySlug,
    required this.district,
    required this.wagePerWorker,
    required this.startAt,
    required this.endAt,
  });

  final String? categorySlug;
  final String district;
  final int wagePerWorker;
  final DateTime startAt;
  final DateTime endAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final range = ref
        .watch(wageRangeProvider((categorySlug ?? '', district)))
        .value;
    if (range == null) return const SizedBox.shrink();
    final daily = wagePerWorker ~/ jobDays(startAt, endAt);
    final level = wageLevel(range, daily);
    final label = switch (level) {
      WageLevel.below => l10n.wageBelow,
      WageLevel.fair => l10n.wageFair,
      WageLevel.above => l10n.wageAbove,
    };
    final basis = l10n.wageBasis(
      formatRupiah(range.p25),
      formatRupiah(range.p75),
      range.sampleSize,
    );
    return level == WageLevel.below
        ? InlineMessage.warning(text: '$label. $basis')
        : InlineMessage.info(text: '$label. $basis');
  }
}
