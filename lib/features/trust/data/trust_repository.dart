import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/uuid.dart';
import '../../applications/data/applications_repository.dart';
import '../logic/trust_models.dart';

/// "Pekerjaan Selesai", reviews, and reports (PRD 7.5, 7.6, 7.7). Rules are
/// enforced by the RPC functions and RLS.
abstract class TrustRepository {
  String get userId;
  Future<List<CrewMember>> crew(String jobId);

  /// [applicationId] null marks every worker still working as done.
  Future<void> completeWork(String jobId, {String? applicationId});
  Future<void> review(
    String jobId,
    String revieweeId, {
    required int rating,
    String? comment,
  });

  /// Whether I already reviewed [revieweeId] for [jobId].
  Future<bool> hasReviewed(String jobId, String revieweeId);
  Future<void> report(ReportDraft draft);

  /// Reviews of [userId] that are already visible (RLS: visible_at passed).
  Future<List<ReviewItem>> reviewsOf(String userId);

  /// Reviews I wrote, including the ones not shown to others yet.
  Future<List<ReviewItem>> reviewsByMe();

  /// The employer says this worker did not come (BR-11).
  Future<void> claimNoShow(String applicationId);

  /// The claim on my application, if any.
  Future<NoShowClaim?> claimFor(String applicationId);

  /// The worker answers within 24 hours, with words and optional photos.
  Future<void> rebut(String claimId, String text, List<String> photoPaths);
}

class SupabaseTrustRepository implements TrustRepository {
  SupabaseTrustRepository(this._client);

  final SupabaseClient _client;

  @override
  String get userId => _client.auth.currentUser!.id;

  Future<T> _rpc<T>(String name, Map<String, dynamic> params) async {
    try {
      return await _client.rpc<T>(name, params: params);
    } on PostgrestException catch (e) {
      throw ActionException(e.message);
    }
  }

  @override
  Future<List<CrewMember>> crew(String jobId) async {
    final rows = await _rpc<List<dynamic>>('job_crew', {'p_job_id': jobId});
    return rows.cast<Map<String, dynamic>>().map(CrewMember.fromRow).toList();
  }

  @override
  Future<void> completeWork(String jobId, {String? applicationId}) => _rpc<int>(
    'complete_work',
    {'p_job_id': jobId, 'p_application_id': applicationId},
  );

  @override
  Future<void> review(
    String jobId,
    String revieweeId, {
    required int rating,
    String? comment,
  }) => _rpc<void>('submit_review', {
    'p_job_id': jobId,
    'p_reviewee_id': revieweeId,
    'p_rating': rating,
    'p_comment': comment,
  });

  @override
  Future<bool> hasReviewed(String jobId, String revieweeId) async {
    final row = await _client
        .from('reviews')
        .select('id')
        .eq('job_id', jobId)
        .eq('reviewer_id', userId)
        .eq('reviewee_id', revieweeId)
        .maybeSingle();
    return row != null;
  }

  /// Uploads evidence into my folder of the private bucket.
  Future<List<String>> _uploadEvidence(List<String> localPaths) async {
    final paths = <String>[];
    for (final local in localPaths) {
      final path = '$userId/${uuidV4()}.jpg';
      await _client.storage
          .from('report-evidence')
          .uploadBinary(
            path,
            await File(local).readAsBytes(),
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
      paths.add(path);
    }
    return paths;
  }

  @override
  Future<void> report(ReportDraft draft) async {
    try {
      final paths = await _uploadEvidence(draft.photoPaths);
      await _client.from('reports').insert({
        'reporter_id': userId,
        'target_type': draft.target.name,
        'target_id': draft.targetId,
        'category': draft.category.slug,
        'description': draft.description.trim().isEmpty
            ? null
            : draft.description.trim(),
        'evidence_paths': paths,
      });
    } on PostgrestException catch (e) {
      throw ActionException(e.message);
    } on StorageException catch (e) {
      throw ActionException(e.message);
    }
  }

  @override
  Future<List<ReviewItem>> reviewsOf(String userId) async {
    final rows = await _client
        .from('reviews')
        .select(
          'rating, comment, created_at, jobs(title), '
          'reviewer:profiles!reviews_reviewer_id_fkey(full_name)',
        )
        .eq('reviewee_id', userId)
        .lte('visible_at', DateTime.now().toUtc().toIso8601String())
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(ReviewItem.fromRow).toList();
  }

  @override
  Future<List<ReviewItem>> reviewsByMe() async {
    // RLS: a writer always sees their own reviews.
    final rows = await _client
        .from('reviews')
        .select(
          'rating, comment, created_at, visible_at, jobs(title), '
          'reviewee:profiles!reviews_reviewee_id_fkey(full_name)',
        )
        .eq('reviewer_id', userId)
        .order('created_at', ascending: false)
        .limit(50);
    return [
      for (final row in rows) ReviewItem.fromRow(row, person: 'reviewee'),
    ];
  }

  @override
  Future<void> claimNoShow(String applicationId) =>
      _rpc<String>('claim_no_show', {'p_application_id': applicationId});

  @override
  Future<NoShowClaim?> claimFor(String applicationId) async {
    final row = await _client
        .from('no_show_claims')
        .select('id, status, rebuttal_deadline')
        .eq('application_id', applicationId)
        .maybeSingle();
    return row == null ? null : NoShowClaim.fromRow(row);
  }

  @override
  Future<void> rebut(
    String claimId,
    String text,
    List<String> photoPaths,
  ) async {
    try {
      final paths = await _uploadEvidence(photoPaths);
      await _rpc<void>('rebut_no_show', {
        'p_claim_id': claimId,
        'p_text': text,
        'p_evidence_paths': paths,
      });
    } on StorageException catch (e) {
      throw ActionException(e.message);
    }
  }
}
