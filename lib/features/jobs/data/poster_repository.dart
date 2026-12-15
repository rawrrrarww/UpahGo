import 'package:supabase_flutter/supabase_flutter.dart';

/// What the job detail shows about the poster.
class PosterSummary {
  const PosterSummary({
    required this.name,
    this.district,
    this.rating,
    this.ratingCount = 0,
    this.jobsPosted = 0,
    this.lastActive,
    this.avatarUrl,
  });

  final String name;
  final String? district;
  final double? rating;
  final int ratingCount;
  final int jobsPosted;
  final DateTime? lastActive;
  final String? avatarUrl;

  static PosterSummary fromRow(Map<String, dynamic> row, {String? avatarUrl}) =>
      PosterSummary(
        name: row['full_name'] as String? ?? '',
        district: row['district_name'] as String?,
        rating: (row['rating_avg'] as num?)?.toDouble(),
        ratingCount: (row['rating_count'] as num?)?.toInt() ?? 0,
        jobsPosted: (row['jobs_posted'] as num?)?.toInt() ?? 0,
        lastActive: row['last_active_at'] == null
            ? null
            : DateTime.parse(row['last_active_at'] as String).toLocal(),
        avatarUrl: avatarUrl,
      );
}

abstract class PosterRepository {
  Future<PosterSummary?> summary(String userId);

  /// Marks me as active now (written at most every 5 minutes).
  Future<void> touchActive();
}

class SupabasePosterRepository implements PosterRepository {
  SupabasePosterRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<PosterSummary?> summary(String userId) async {
    final rows = await _client.rpc<List<dynamic>>(
      'poster_summary',
      params: {'p_user_id': userId},
    );
    if (rows.isEmpty) return null;
    final row = rows.first as Map<String, dynamic>;
    final path = row['avatar_path'] as String?;
    return PosterSummary.fromRow(
      row,
      avatarUrl: path == null
          ? null
          : _client.storage.from('avatars').getPublicUrl(path),
    );
  }

  @override
  Future<void> touchActive() async {
    try {
      await _client.rpc<void>('touch_last_active');
    } on Object {
      // Best effort: being offline must not break the app.
    }
  }
}
