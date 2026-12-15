import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/offline/offline_store.dart';
import '../logic/job_listing.dart';

/// Reading jobs (F-AI-04, search, detail). Ranking happens in Postgres.
abstract class JobFeedRepository {
  Future<List<JobListing>> feed(JobFilter filter);
  Future<JobListing?> job(String id);
  Future<void> dismiss(String jobId);
  Future<int> maxDistanceKm();
  Future<void> setMaxDistanceKm(int km);
}

class SupabaseJobFeedRepository implements JobFeedRepository {
  SupabaseJobFeedRepository(this._client, [this._cache]);

  final SupabaseClient _client;

  /// Last results for offline reading (PRD Bab 10).
  final OfflineStore? _cache;

  String get _userId => _client.auth.currentUser!.id;

  Future<List<JobListing>> _rpc(Map<String, dynamic> params) async {
    final key = 'job_feed:${jsonEncode(params)}';
    List<dynamic> rows;
    try {
      rows = await _client.rpc<List<dynamic>>('job_feed', params: params);
      await _cache?.write(key, rows);
    } catch (e) {
      final cached = isOfflineError(e) ? await _cache?.read(key) : null;
      if (cached is! List) rethrow;
      rows = cached;
    }
    return rows.cast<Map<String, dynamic>>().map(JobListing.fromRow).toList();
  }

  @override
  Future<List<JobListing>> feed(JobFilter filter) => _rpc({
    'p_query': filter.query,
    'p_green_only': filter.greenOnly,
    'p_job_type': filter.jobType,
    'p_any_distance': filter.anyDistance,
    'p_category_slug': filter.category?.slug,
  });

  @override
  Future<JobListing?> job(String id) async {
    final rows = await _rpc({'p_job_id': id});
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<void> dismiss(String jobId) async {
    await _client.from('job_dismissals').upsert({
      'user_id': _userId,
      'job_id': jobId,
    });
  }

  @override
  Future<int> maxDistanceKm() async {
    final row = await _client
        .from('profiles')
        .select('max_distance_km')
        .eq('id', _userId)
        .single();
    return row['max_distance_km'] as int;
  }

  @override
  Future<void> setMaxDistanceKm(int km) async {
    await _client
        .from('profiles')
        .update({'max_distance_km': km})
        .eq('id', _userId);
  }
}
