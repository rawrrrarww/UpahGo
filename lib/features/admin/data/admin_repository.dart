import 'package:supabase_flutter/supabase_flutter.dart';

import '../../applications/data/applications_repository.dart';
import '../../applications/logic/cv_builder.dart';

/// Moderation for UpahGo staff (PRD Bab 4, 7.7, BR-11). Every RPC checks
/// profiles.is_admin on the server.
abstract class AdminRepository {
  /// Whether the signed-in account is staff (for the web panel's gate).
  Future<bool> isAdmin();
  Future<List<Map<String, dynamic>>> pendingVerifications();
  Future<void> decideVerification(String userId, {required bool approve});
  Future<List<Map<String, dynamic>>> heldJobs();
  Future<void> moderateJob(String jobId, {required bool approve});
  Future<List<Map<String, dynamic>>> openReports();
  Future<void> resolveReport(String reportId, String action, String? note);
  Future<List<Map<String, dynamic>>> openClaims();
  Future<void> decideClaim(String claimId, {required bool uphold});
  Future<Map<String, dynamic>> metrics();

  /// Users, newest first; [query] filters by name or district.
  Future<List<Map<String, dynamic>>> users(String query);

  /// One user's CV data, the fields a CV is built from.
  Future<Cv> userCv(String userId);

  /// Suspend ([active] false) or reactivate an account.
  Future<void> setAccountStatus(String userId, {required bool active});

  /// Short-lived link to a private KTP/selfie/evidence file.
  Future<String?> fileUrl(String bucket, String path);

  /// What happened lately across the app, newest first.
  Future<List<Map<String, dynamic>>> activity();

  /// Every job; [status] and [query] narrow the list.
  Future<List<Map<String, dynamic>>> allJobs(String? status, String query);

  /// One job with its applicants, payment and chats.
  Future<Map<String, dynamic>> jobDetail(String jobId);

  /// Every chat, latest first.
  Future<List<Map<String, dynamic>>> threads();

  /// One chat's messages, oldest first.
  Future<List<Map<String, dynamic>>> threadMessages(String threadId);

  /// Payments, wallet entries and withdrawals, newest first.
  Future<List<Map<String, dynamic>>> transactions();

  /// Every review, newest first.
  Future<List<Map<String, dynamic>>> reviews();
}

class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository(this._client);

  final SupabaseClient _client;

  Future<T> _rpc<T>(String name, [Map<String, dynamic>? params]) async {
    try {
      return await _client.rpc<T>(name, params: params);
    } on PostgrestException catch (e) {
      throw ActionException(e.message);
    }
  }

  Future<List<Map<String, dynamic>>> _list(String name) async =>
      (await _rpc<List<dynamic>>(name)).cast<Map<String, dynamic>>();

  @override
  Future<bool> isAdmin() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return false;
    final row = await _client
        .from('profiles')
        .select('is_admin')
        .eq('id', userId)
        .maybeSingle();
    return row?['is_admin'] as bool? ?? false;
  }

  @override
  Future<List<Map<String, dynamic>>> pendingVerifications() =>
      _list('admin_pending_verifications');

  @override
  Future<void> decideVerification(String userId, {required bool approve}) =>
      _rpc<void>('admin_decide_verification', {
        'p_user_id': userId,
        'p_approve': approve,
      });

  @override
  Future<List<Map<String, dynamic>>> heldJobs() => _list('admin_held_jobs');

  @override
  Future<void> moderateJob(String jobId, {required bool approve}) => _rpc<void>(
    'admin_moderate_job',
    {'p_job_id': jobId, 'p_approve': approve},
  );

  @override
  Future<List<Map<String, dynamic>>> openReports() =>
      _list('admin_open_reports');

  @override
  Future<void> resolveReport(String reportId, String action, String? note) =>
      _rpc<void>('admin_resolve_report', {
        'p_report_id': reportId,
        'p_action': action,
        'p_note': note,
      });

  @override
  Future<List<Map<String, dynamic>>> openClaims() => _list('admin_open_claims');

  @override
  Future<void> decideClaim(String claimId, {required bool uphold}) =>
      _rpc<void>('admin_decide_claim', {
        'p_claim_id': claimId,
        'p_uphold': uphold,
      });

  @override
  Future<Map<String, dynamic>> metrics() =>
      _rpc<Map<String, dynamic>>('admin_metrics');

  @override
  Future<String?> fileUrl(String bucket, String path) async {
    try {
      return await _client.storage.from(bucket).createSignedUrl(path, 300);
    } on StorageException {
      return null;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> users(String query) async =>
      (await _rpc<List<dynamic>>('admin_users', {
        'p_query': query.trim().isEmpty ? null : query.trim(),
      })).cast<Map<String, dynamic>>();

  @override
  Future<Cv> userCv(String userId) async {
    final row = await _rpc<Map<String, dynamic>>('admin_user_cv', {
      'p_user_id': userId,
    });
    return Cv(
      name: row['name'] as String? ?? '',
      district: row['district'] as String? ?? '',
      summary: row['summary'] as String? ?? '',
      educationLevel: row['education_level'] as String?,
      skills: (row['skills'] as List).cast<String>(),
      experiences: (row['experiences'] as List)
          .cast<Map<String, dynamic>>()
          .map(CvExperience.fromJson)
          .toList(),
      certifications: (row['certifications'] as List).cast<String>(),
    );
  }

  @override
  Future<void> setAccountStatus(String userId, {required bool active}) =>
      _rpc<void>('admin_set_account_status', {
        'p_user_id': userId,
        'p_status': active ? 'active' : 'suspended',
      });

  @override
  Future<List<Map<String, dynamic>>> activity() => _list('admin_activity');

  @override
  Future<List<Map<String, dynamic>>> allJobs(
    String? status,
    String query,
  ) async => (await _rpc<List<dynamic>>('admin_all_jobs', {
    'p_status': status,
    'p_query': query.trim().isEmpty ? null : query.trim(),
  })).cast<Map<String, dynamic>>();

  @override
  Future<Map<String, dynamic>> jobDetail(String jobId) =>
      _rpc<Map<String, dynamic>>('admin_job_detail', {'p_job_id': jobId});

  @override
  Future<List<Map<String, dynamic>>> threads() => _list('admin_threads');

  @override
  Future<List<Map<String, dynamic>>> threadMessages(String threadId) async =>
      (await _rpc<List<dynamic>>('admin_thread_messages', {
        'p_thread_id': threadId,
      })).cast<Map<String, dynamic>>();

  @override
  Future<List<Map<String, dynamic>>> transactions() =>
      _list('admin_transactions');

  @override
  Future<List<Map<String, dynamic>>> reviews() => _list('admin_reviews');
}
