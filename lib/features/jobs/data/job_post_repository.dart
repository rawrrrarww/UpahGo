import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/formats.dart';
import '../logic/job_categories.dart';
import '../logic/job_draft.dart';
import 'job_photo_storage.dart';

enum PublishOutcome { published, held, rejected }

/// What posting returned; [jobId] is null when the job was rejected.
typedef Published = ({PublishOutcome outcome, String? jobId});

enum PostFailure {
  dailyLimit,
  aiUnavailable,
  restricted,
  startPast,
  photoFailed,
  failed,
}

class PostException implements Exception {
  const PostException(this.failure);
  final PostFailure failure;

  @override
  String toString() => 'PostException($failure)';
}

class AiJob {
  const AiJob(this.draft, {this.suggestedGreen});
  final JobDraft draft;
  final JobCategory? suggestedGreen;
}

abstract class JobPostRepository {
  Future<bool> hasAiConsent();
  Future<void> giveAiConsent();
  Future<AiJob> extract(String answer);

  /// The same, from a Gemini Live voice transcript.
  Future<AiJob> extractTranscript(String transcript);

  /// [autoFind]: "Posting dan cari pekerja" (F-AI-08) right after posting.
  Future<Published> publish(JobDraft draft, {bool autoFind = false});
}

class SupabaseJobPostRepository implements JobPostRepository {
  SupabaseJobPostRepository(this._client, this._photos);

  final SupabaseClient _client;
  final JobPhotoStorage _photos;

  String get _userId => _client.auth.currentUser!.id;

  @override
  Future<bool> hasAiConsent() async {
    final row = await _client
        .from('ai_conversations')
        .select('consented_at')
        .eq('user_id', _userId)
        .eq('feature', 'job_post')
        .maybeSingle();
    return row?['consented_at'] != null;
  }

  @override
  Future<void> giveAiConsent() async {
    await _client.from('ai_conversations').upsert({
      'user_id': _userId,
      'feature': 'job_post',
      'consented_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id,feature');
  }

  @override
  Future<AiJob> extract(String answer) => _extract({'answer': answer});

  @override
  Future<AiJob> extractTranscript(String transcript) =>
      _extract({'transcript': transcript});

  Future<AiJob> _extract(Map<String, dynamic> body) async {
    try {
      final response = await _client.functions
          .invoke('job-extract', body: body)
          .timeout(const Duration(seconds: 40));
      final data = response.data as Map<String, dynamic>;
      final category = JobCategory.fromSlug(data['category'] as String?);
      return AiJob(
        JobDraft.fromExtraction(data),
        suggestedGreen: category?.isGreen == true ? category : null,
      );
    } on FunctionException catch (e) {
      throw PostException(
        e.status == 429 ? PostFailure.dailyLimit : PostFailure.aiUnavailable,
      );
    } on Object {
      throw const PostException(PostFailure.aiUnavailable);
    }
  }

  @override
  Future<Published> publish(JobDraft draft, {bool autoFind = false}) async {
    final photoPaths = await uploadJobPhotos(
      _photos,
      draft,
      onFailure: () => const PostException(PostFailure.photoFailed),
    );
    final online = draft.workMode == WorkMode.online;
    try {
      final result = await _client.rpc<Map<String, dynamic>>(
        'publish_job',
        params: {
          'p_title': draft.title,
          'p_category_slug': draft.category!.slug,
          'p_description': draft.description,
          'p_district_name': draft.district,
          'p_address': online ? '' : draft.address,
          'p_latitude': online ? null : draft.point!.latitude,
          'p_longitude': online ? null : draft.point!.longitude,
          'p_workers_needed': draft.workers,
          'p_responsibilities': draft.responsibilities,
          'p_qualifications': draft.qualifications,
          'p_job_type': draft.jobType!.name,
          'p_start_at': draft.startAt!.toUtc().toIso8601String(),
          'p_end_at': draft.endAt!.toUtc().toIso8601String(),
          'p_working_hours':
              '${formatMinutes(draft.startMinutes!)}-${formatMinutes(draft.endMinutes!)}',
          'p_wage_per_worker': draft.wage,
          'p_work_mode': (draft.workMode ?? WorkMode.onsite).name,
          'p_photo_paths': photoPaths,
        },
      );
      final outcome = PublishOutcome.values.byName(result['result'] as String);
      final jobId = result['job_id'] as String?;
      if (autoFind && outcome != PublishOutcome.rejected && jobId != null) {
        // A held job gets its first wave once an admin approves it.
        await _client.rpc<int>('start_auto_find', params: {'p_job_id': jobId});
      }
      return (
        outcome: outcome,
        jobId: outcome == PublishOutcome.rejected ? null : jobId,
      );
    } on PostgrestException catch (e) {
      throw PostException(switch (e.message) {
        'posting_restricted' => PostFailure.restricted,
        'start_in_past' => PostFailure.startPast,
        _ => PostFailure.failed,
      });
    } on Object {
      throw const PostException(PostFailure.failed);
    }
  }
}

/// Uploads newly picked photos after the stored ones, in order. A failed
/// upload stops the save so the job never posts without a chosen photo.
Future<List<String>> uploadJobPhotos(
  JobPhotoStorage photos,
  JobDraft draft, {
  required Exception Function() onFailure,
}) async {
  final paths = [...draft.photoPaths];
  try {
    for (final bytes in draft.newPhotos) {
      paths.add(await photos.upload(bytes));
    }
  } on Object {
    throw onFailure();
  }
  return paths;
}
