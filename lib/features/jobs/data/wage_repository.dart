import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

/// F-AI-06: the fair daily wage range for a category + kecamatan, from wages
/// agreed on finished work (outliers dropped). Null until 30 samples exist,
/// and then the feature stays hidden (PRD "Sebelum data cukup").
class WageRange {
  const WageRange({
    required this.sampleSize,
    required this.median,
    required this.p25,
    required this.p75,
  });

  factory WageRange.fromJson(Map<String, dynamic> json) => WageRange(
    sampleSize: (json['sample_size'] as num).toInt(),
    median: (json['median'] as num).toInt(),
    p25: (json['p25'] as num).toInt(),
    p75: (json['p75'] as num).toInt(),
  );

  final int sampleSize;
  final int median;
  final int p25;
  final int p75;
}

enum WageLevel { below, fair, above }

/// Whole days the job covers, at least one (same rule as the database).
int jobDays(DateTime start, DateTime end) =>
    (end.difference(start).inMinutes / (24 * 60)).ceil().clamp(1, 100000);

/// "di bawah kisaran", "wajar", "di atas kisaran" for a daily wage.
WageLevel wageLevel(WageRange range, int dailyWage) => dailyWage < range.p25
    ? WageLevel.below
    : dailyWage > range.p75
    ? WageLevel.above
    : WageLevel.fair;

abstract class WageRepository {
  Future<WageRange?> range(String categorySlug, String district);
}

class SupabaseWageRepository implements WageRepository {
  SupabaseWageRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<WageRange?> range(String categorySlug, String district) async {
    final row = await _client.rpc<Map<String, dynamic>?>(
      'wage_range',
      params: {'p_category_slug': categorySlug, 'p_district_name': district},
    );
    return row == null ? null : WageRange.fromJson(row);
  }
}

final wageRepositoryProvider = Provider<WageRepository>(
  (ref) => SupabaseWageRepository(ref.watch(supabaseClientProvider)),
);

final wageRangeProvider = FutureProvider.autoDispose
    .family<WageRange?, (String category, String district)>((ref, key) {
      if (key.$1.isEmpty || key.$2.trim().isEmpty) return null;
      return ref.watch(wageRepositoryProvider).range(key.$1, key.$2);
    });
