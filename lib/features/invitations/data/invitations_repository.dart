import 'package:supabase_flutter/supabase_flutter.dart';

import '../../applications/data/applications_repository.dart';
import '../../jobs/logic/job_categories.dart';

/// One invitation from F-AI-08, seen by the worker or the employer.
class Invitation {
  const Invitation({
    required this.id,
    required this.jobId,
    required this.status,
    required this.wave,
    this.jobTitle = '',
    this.districtName = '',
    this.wage = 0,
    this.startAt,
    this.workerName = '',
    this.photoPath,
    this.category,
  });

  factory Invitation.fromRow(Map<String, dynamic> row) {
    final job = row['jobs'] as Map<String, dynamic>?;
    final worker = row['worker'] as Map<String, dynamic>?;
    return Invitation(
      id: row['id'] as String,
      jobId: row['job_id'] as String,
      status: row['status'] as String,
      wave: (row['wave'] as num).toInt(),
      jobTitle: job?['title'] as String? ?? '',
      districtName: job?['district_name'] as String? ?? '',
      wage: (job?['wage_per_worker'] as num?)?.toInt() ?? 0,
      startAt: job?['start_at'] == null
          ? null
          : DateTime.parse(job!['start_at'] as String).toLocal(),
      workerName: worker?['full_name'] as String? ?? '',
      photoPath: (job?['photo_paths'] as List?)?.cast<String>().firstOrNull,
      category: JobCategory.fromSlug(job?['category_slug'] as String?),
    );
  }

  final String id;
  final String jobId;

  /// sent, seen, accepted, rejected.
  final String status;
  final int wave;
  final String jobTitle;
  final String districtName;
  final int wage;
  final DateTime? startAt;
  final String workerName;

  /// The job's first photo and category, for the list thumbnail.
  final String? photoPath;
  final JobCategory? category;

  bool get open => status == 'sent' || status == 'seen';
}

/// A worker who fits a job (F-AI-08), best first. [matchedSkills] and
/// [matchedExperiences] are the reason shown to the employer; the score never
/// uses gender, religion, ethnicity, photo, marital status or age.
class SuggestedWorker {
  const SuggestedWorker({
    required this.workerId,
    required this.name,
    required this.score,
    this.avatarUrl,
    this.rating,
    this.jobsCompleted = 0,
    this.distanceKm,
    this.matchedSkills = const [],
    this.matchedExperiences = const [],
    this.invited = false,
  });

  final String workerId;
  final String name;
  final int score;
  final String? avatarUrl;

  /// Null until the worker has a review.
  final double? rating;
  final int jobsCompleted;
  final double? distanceKm;
  final List<String> matchedSkills;
  final List<String> matchedExperiences;
  final bool invited;

  SuggestedWorker invitedNow() => SuggestedWorker(
    workerId: workerId,
    name: name,
    score: score,
    avatarUrl: avatarUrl,
    rating: rating,
    jobsCompleted: jobsCompleted,
    distanceKm: distanceKm,
    matchedSkills: matchedSkills,
    matchedExperiences: matchedExperiences,
    invited: true,
  );
}

/// F-AI-08: invitations in waves; the worker decides (Terima / Tolak / Nego).
abstract class InvitationsRepository {
  Future<List<Invitation>> mine();
  Future<void> markSeen();

  /// [cv] is attached as the application's CV when accepting.
  Future<void> respond(
    String invitationId, {
    required bool accept,
    Map<String, dynamic>? cv,
  });
  Future<List<Invitation>> forJob(String jobId);
  Future<bool> autoFindOn(String jobId);
  Future<void> startAutoFind(String jobId);

  /// Workers who fit [jobId], best first (poster only).
  Future<List<SuggestedWorker>> suggestWorkers(String jobId);

  /// Invites one worker from [suggestWorkers] by hand.
  Future<void> inviteWorker(String jobId, String workerId);
  Future<bool> acceptsInvitations();
  Future<void> setAcceptsInvitations(bool value);
}

class SupabaseInvitationsRepository implements InvitationsRepository {
  SupabaseInvitationsRepository(this._client);

  final SupabaseClient _client;

  String get _userId => _client.auth.currentUser!.id;

  Future<T> _rpc<T>(String name, [Map<String, dynamic>? params]) async {
    try {
      return await _client.rpc<T>(name, params: params);
    } on PostgrestException catch (e) {
      throw ActionException(e.message);
    }
  }

  @override
  Future<List<Invitation>> mine() async {
    final rows = await _client
        .from('invitations')
        .select(
          'id, job_id, status, wave, '
          'jobs(title, district_name, wage_per_worker, start_at, '
          'photo_paths, category_slug)',
        )
        .eq('worker_id', _userId)
        // Answered invitations leave the list: an accepted one lives on in
        // Lamaranku, a rejected one is done.
        .inFilter('status', ['sent', 'seen'])
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(Invitation.fromRow).toList();
  }

  @override
  Future<void> markSeen() => _rpc<void>('mark_invitations_seen');

  @override
  Future<void> respond(
    String invitationId, {
    required bool accept,
    Map<String, dynamic>? cv,
  }) => _rpc<void>('respond_invitation', {
    'p_invitation_id': invitationId,
    'p_accept': accept,
    'p_cv': cv ?? <String, dynamic>{},
  });

  @override
  Future<List<Invitation>> forJob(String jobId) async {
    final rows = await _client
        .from('invitations')
        .select(
          'id, job_id, status, wave, '
          'worker:profiles!invitations_worker_id_fkey(full_name)',
        )
        .eq('job_id', jobId)
        .order('wave')
        .order('created_at');
    return rows.map(Invitation.fromRow).toList();
  }

  @override
  Future<bool> autoFindOn(String jobId) async {
    final row = await _client
        .from('jobs')
        .select('auto_find_workers')
        .eq('id', jobId)
        .maybeSingle();
    return row?['auto_find_workers'] as bool? ?? false;
  }

  @override
  Future<void> startAutoFind(String jobId) =>
      _rpc<int>('start_auto_find', {'p_job_id': jobId});

  @override
  Future<List<SuggestedWorker>> suggestWorkers(String jobId) async {
    final rows = await _rpc<List<dynamic>>('suggest_workers', {
      'p_job_id': jobId,
    });
    final avatars = _client.storage.from('avatars');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        SuggestedWorker(
          workerId: row['worker_id'] as String,
          name: row['full_name'] as String? ?? '',
          score: (row['score'] as num).toInt(),
          avatarUrl: row['avatar_path'] == null
              ? null
              : avatars.getPublicUrl(row['avatar_path'] as String),
          rating: (row['rating_count'] as num? ?? 0) > 0
              ? (row['rating_avg'] as num?)?.toDouble()
              : null,
          jobsCompleted: (row['jobs_completed'] as num?)?.toInt() ?? 0,
          distanceKm: (row['distance_km'] as num?)?.toDouble(),
          matchedSkills: ((row['matched_skills'] as List?) ?? const [])
              .cast<String>(),
          matchedExperiences:
              ((row['matched_experiences'] as List?) ?? const [])
                  .cast<String>(),
          invited: row['invited'] as bool? ?? false,
        ),
    ];
  }

  @override
  Future<void> inviteWorker(String jobId, String workerId) =>
      _rpc<void>('invite_worker', {'p_job_id': jobId, 'p_worker_id': workerId});

  @override
  Future<bool> acceptsInvitations() async {
    final row = await _client
        .from('profiles')
        .select('accept_invitations')
        .eq('id', _userId)
        .single();
    return row['accept_invitations'] as bool? ?? true;
  }

  @override
  Future<void> setAcceptsInvitations(bool value) async {
    await _client
        .from('profiles')
        .update({'accept_invitations': value})
        .eq('id', _userId);
  }
}
