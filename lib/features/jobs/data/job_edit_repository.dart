import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/device/device_inputs.dart';
import '../../../core/utils/formats.dart';
import '../../applications/data/applications_repository.dart';
import '../logic/job_categories.dart';
import '../logic/job_draft.dart';
import 'job_photo_storage.dart';
import 'job_post_repository.dart';

enum EditFailure {
  notEditable,
  workersBelowAccepted,
  startPast,
  photoFailed,
  failed,
}

class EditException implements Exception {
  const EditException(this.failure);
  final EditFailure failure;

  @override
  String toString() => 'EditException($failure)';
}

/// Editing or cancelling my job (PRD 7.2, BR-03). The server moderates the new text
/// again and asks applicants to re-confirm a changed wage.
abstract class JobEditRepository {
  /// Null when the job is no longer editable (not open, or not mine).
  Future<JobDraft?> load(String jobId);
  Future<PublishOutcome> save(String jobId, JobDraft draft);

  /// Before payment only (PRD 7.2, BR-07).
  Future<void> cancel(String jobId);

  /// Exact address; null unless I posted the job or was accepted (Bab 10).
  Future<String?> exactAddress(String jobId);
}

class SupabaseJobEditRepository implements JobEditRepository {
  SupabaseJobEditRepository(this._client, this._photos);

  final SupabaseClient _client;
  final JobPhotoStorage _photos;

  @override
  Future<JobDraft?> load(String jobId) async {
    final row = await _client.rpc<Map<String, dynamic>?>(
      'job_for_edit',
      params: {'p_job_id': jobId},
    );
    return row == null ? null : draftFromRow(row);
  }

  /// Times come back in UTC; the form works in local time.
  static JobDraft draftFromRow(Map<String, dynamic> row) {
    final start = DateTime.parse(row['start_at'] as String).toLocal();
    final end = DateTime.parse(row['end_at'] as String).toLocal();
    final lat = (row['latitude'] as num?)?.toDouble();
    final lng = (row['longitude'] as num?)?.toDouble();
    return JobDraft(
      title: row['title'] as String? ?? '',
      category: JobCategory.fromSlug(row['category_slug'] as String?),
      description: row['description'] as String? ?? '',
      district: row['district_name'] as String? ?? '',
      address: row['address'] as String? ?? '',
      point: lat == null || lng == null ? null : GeoPoint(lat, lng),
      workers: (row['workers_needed'] as num?)?.toInt(),
      responsibilities: ((row['responsibilities'] as List?) ?? const [])
          .cast<String>(),
      qualifications: ((row['qualifications'] as List?) ?? const [])
          .cast<String>(),
      jobType: JobType.values.asNameMap()[row['job_type']],
      startDate: DateTime(start.year, start.month, start.day),
      endDate: DateTime(end.year, end.month, end.day),
      startMinutes: start.hour * 60 + start.minute,
      endMinutes: end.hour * 60 + end.minute,
      wage: (row['wage_per_worker'] as num?)?.toInt(),
      // Jobs saved before work mode existed are onsite.
      workMode:
          WorkMode.values.asNameMap()[row['work_mode']] ?? WorkMode.onsite,
      photoPaths: ((row['photo_paths'] as List?) ?? const []).cast<String>(),
    );
  }

  @override
  Future<PublishOutcome> save(String jobId, JobDraft draft) async {
    final photoPaths = await uploadJobPhotos(
      _photos,
      draft,
      onFailure: () => const EditException(EditFailure.photoFailed),
    );
    final online = draft.workMode == WorkMode.online;
    try {
      final result = await _client.rpc<Map<String, dynamic>>(
        'update_job',
        params: {
          'p_job_id': jobId,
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
      return PublishOutcome.values.byName(result['result'] as String);
    } on PostgrestException catch (e) {
      throw EditException(switch (e.message) {
        'not_editable' || 'not_found' => EditFailure.notEditable,
        'workers_below_accepted' => EditFailure.workersBelowAccepted,
        'start_in_past' => EditFailure.startPast,
        _ => EditFailure.failed,
      });
    } on Object {
      throw const EditException(EditFailure.failed);
    }
  }

  @override
  Future<void> cancel(String jobId) async {
    try {
      await _client.rpc<void>('cancel_job', params: {'p_job_id': jobId});
    } on PostgrestException catch (e) {
      throw ActionException(e.message);
    }
  }

  @override
  Future<String?> exactAddress(String jobId) async {
    // RLS returns the row only to the poster and accepted workers.
    final row = await _client
        .from('job_locations')
        .select('address')
        .eq('job_id', jobId)
        .maybeSingle();
    return row?['address'] as String?;
  }
}
