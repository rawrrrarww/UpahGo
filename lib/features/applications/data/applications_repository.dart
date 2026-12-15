import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/uuid.dart';
import '../../jobs/logic/job_categories.dart';
import '../logic/cv_builder.dart';
import '../logic/models.dart';

/// A rule the server refused, by its error code (see the RPC functions).
class ActionException implements Exception {
  const ActionException(this.code);
  final String code;

  @override
  String toString() => 'ActionException($code)';
}

/// Applying, answering applicants, and chat (PRD 7.3). All state changes are
/// RPC functions that enforce the rules.
abstract class ApplicationsRepository {
  String get userId;
  Future<CvSource> cvSource();
  Future<void> apply(String jobId, Cv cv);
  Future<List<MyApplication>> myApplications();
  Future<MyApplication?> myApplicationFor(String jobId);
  Future<List<MyJob>> myJobs();
  Future<List<Applicant>> applicants(String jobId);
  Future<void> respond(String applicationId, {required bool accept});
  Future<void> confirmWage(String applicationId, {required bool agree});
  Future<void> withdraw(String applicationId);
  Future<String> openChat(String jobId, {String? workerId});
  Future<List<ChatThread>> threads();
  Stream<List<ChatMessage>> messages(String threadId);
  Future<void> sendText(String threadId, String text);

  /// Uploads a recorded voice message (AAC in .m4a) and posts it.
  Future<void> sendVoice(String threadId, String filePath);

  /// Short-lived link to play a voice message; null when unavailable.
  Future<String?> voiceUrl(String voicePath);
  Future<void> offerWage(String threadId, int amount);
  Future<void> answerOffer(String messageId, {required bool accept});

  /// Marks the other person's messages in this thread as read.
  Future<void> markRead(String threadId);

  /// Threads with a message from the other person I have not opened yet.
  Future<Set<String>> unreadThreadIds();

  /// The wage the employer accepted from me in chat for [jobId], if any.
  Future<int?> negotiatedWage(String jobId);
}

class SupabaseApplicationsRepository implements ApplicationsRepository {
  SupabaseApplicationsRepository(this._client);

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
  Future<CvSource> cvSource() async {
    final profile = await _client
        .from('profiles')
        .select('full_name, district_name, about, education_level')
        .eq('id', userId)
        .single();
    final skills = await _client
        .from('skills')
        .select('name')
        .eq('user_id', userId);
    final experiences = await _client
        .from('experiences')
        .select(
          'title, duration_months, description, photo_paths, verified_by_upahgo',
        )
        .eq('user_id', userId)
        .order('verified_by_upahgo', ascending: false)
        .order('created_at', ascending: false);
    final certifications = await _client
        .from('certifications')
        .select('name')
        .eq('user_id', userId);
    return CvSource(
      name: profile['full_name'] as String? ?? '',
      district: profile['district_name'] as String? ?? '',
      about: profile['about'] as String? ?? '',
      educationLevel: profile['education_level'] as String?,
      skills: [for (final s in skills) s['name'] as String],
      experiences: experiences.map(CvExperience.fromJson).toList(),
      certifications: [for (final c in certifications) c['name'] as String],
    );
  }

  @override
  Future<void> apply(String jobId, Cv cv) =>
      _rpc<String>('apply_to_job', {'p_job_id': jobId, 'p_cv': cv.toJson()});

  static const _applicationColumns =
      'id, job_id, status, work_status, agreed_wage, needs_wage_reconfirm, '
      'created_at, '
      'jobs(title, wage_per_worker, photo_paths, category_slug, status, '
      'start_at)';

  static MyApplication _application(Map<String, dynamic> row) {
    final job = row['jobs'] as Map<String, dynamic>?;
    return MyApplication(
      id: row['id'] as String,
      jobId: row['job_id'] as String,
      jobTitle: job?['title'] as String? ?? '',
      status: row['status'] as String,
      workStatus: row['work_status'] as String,
      agreedWage: (row['agreed_wage'] as num).toInt(),
      jobWage: (job?['wage_per_worker'] as num?)?.toInt(),
      needsWageReconfirm: row['needs_wage_reconfirm'] as bool,
      photoPath: _firstPhoto(job),
      category: JobCategory.fromSlug(job?['category_slug'] as String?),
      jobStatus: job?['status'] as String? ?? 'open',
      startAt: _time(job?['start_at']),
      createdAt: _time(row['created_at']),
    );
  }

  static String? _firstPhoto(Map<String, dynamic>? job) =>
      (job?['photo_paths'] as List?)?.cast<String>().firstOrNull;

  @override
  Future<List<MyApplication>> myApplications() async {
    final rows = await _client
        .from('applications')
        .select(_applicationColumns)
        .eq('worker_id', userId)
        .order('created_at', ascending: false);
    return rows.map(_application).toList();
  }

  @override
  Future<MyApplication?> myApplicationFor(String jobId) async {
    final row = await _client
        .from('applications')
        .select(_applicationColumns)
        .eq('worker_id', userId)
        .eq('job_id', jobId)
        .maybeSingle();
    return row == null ? null : _application(row);
  }

  @override
  Future<List<MyJob>> myJobs() async {
    final rows = await _client
        .from('jobs')
        .select(
          'id, title, status, moderation_status, wage_per_worker, '
          'workers_needed, photo_paths, category_slug, applications(status)',
        )
        .eq('poster_id', userId)
        .order('created_at', ascending: false);
    return [
      for (final row in rows)
        MyJob(
          id: row['id'] as String,
          title: row['title'] as String,
          status: row['status'] as String,
          moderationStatus: row['moderation_status'] as String,
          wagePerWorker: (row['wage_per_worker'] as num).toInt(),
          workersNeeded: row['workers_needed'] as int,
          photoPath: _firstPhoto(row),
          category: JobCategory.fromSlug(row['category_slug'] as String?),
          // RLS lets the poster read the applications to their own jobs.
          newApplicants: ((row['applications'] as List?) ?? const [])
              .where((a) => (a as Map)['status'] == 'submitted')
              .length,
        ),
    ];
  }

  @override
  Future<List<Applicant>> applicants(String jobId) async {
    final rows = await _rpc<List<dynamic>>('rank_applicants', {
      'p_job_id': jobId,
    });
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        Applicant(
          applicationId: row['application_id'] as String,
          workerId: row['worker_id'] as String,
          name: row['full_name'] as String? ?? '',
          status: row['status'] as String,
          agreedWage: (row['agreed_wage'] as num).toInt(),
          cv: Cv.fromJson(row['cv'] as Map<String, dynamic>),
          score: (row['score'] as num).toInt(),
          needsWageReconfirm: row['needs_wage_reconfirm'] as bool,
          matchedSkills: (row['matched_skills'] as List).cast<String>(),
          experienceMonths: (row['experience_months'] as num).toInt(),
          distanceKm: (row['distance_km'] as num?)?.toDouble(),
          rating: (row['rating'] as num?)?.toDouble(),
          jobsCompleted: (row['jobs_completed'] as num).toInt(),
        ),
    ];
  }

  @override
  Future<void> respond(String applicationId, {required bool accept}) => _rpc(
    'respond_application',
    {'p_application_id': applicationId, 'p_accept': accept},
  );

  @override
  Future<void> confirmWage(String applicationId, {required bool agree}) => _rpc(
    'confirm_wage',
    {'p_application_id': applicationId, 'p_agree': agree},
  );

  @override
  Future<void> withdraw(String applicationId) =>
      _rpc('withdraw_application', {'p_application_id': applicationId});

  @override
  Future<String> openChat(String jobId, {String? workerId}) =>
      _rpc<String>('open_chat', {'p_job_id': jobId, 'p_worker_id': workerId});

  @override
  Future<List<ChatThread>> threads() async {
    final rows = await _client
        .from('chat_threads')
        .select(
          'id, job_id, employer_id, worker_id, created_at, jobs(title, status), '
          'employer:profiles!chat_threads_employer_id_fkey($_person), '
          'worker:profiles!chat_threads_worker_id_fkey($_person), '
          'messages(created_at, sender_id, kind, body, offered_wage)',
        )
        .order('created_at', referencedTable: 'messages', ascending: false)
        .limit(1, referencedTable: 'messages');
    final unread = await unreadThreadIds();
    final threads = [
      for (final row in rows)
        _thread(
          row,
          isEmployer: row['employer_id'] == userId,
          unread: unread.contains(row['id']),
        ),
    ];
    // Unread first, then newest conversation first, like WhatsApp.
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    threads.sort((a, b) {
      if (a.unread != b.unread) return a.unread ? -1 : 1;
      return (b.lastInteraction ?? epoch).compareTo(a.lastInteraction ?? epoch);
    });
    return threads;
  }

  static const _person =
      'full_name, avatar_path, last_active_at, rating_avg, rating_count';

  ChatThread _thread(
    Map<String, dynamic> row, {
    required bool isEmployer,
    bool unread = false,
  }) {
    final other = row[isEmployer ? 'worker' : 'employer'] as Map?;
    final avatar = other?['avatar_path'] as String?;
    final last = (row['messages'] as List?)?.firstOrNull as Map?;
    return ChatThread(
      id: row['id'] as String,
      jobId: row['job_id'] as String,
      jobTitle: (row['jobs'] as Map?)?['title'] as String? ?? '',
      jobStatus: (row['jobs'] as Map?)?['status'] as String? ?? 'open',
      unread: unread,
      otherName: other?['full_name'] as String? ?? '',
      isEmployer: isEmployer,
      otherId: row[isEmployer ? 'worker_id' : 'employer_id'] as String? ?? '',
      otherAvatarUrl: avatar == null
          ? null
          : _client.storage.from('avatars').getPublicUrl(avatar),
      otherLastActive: _time(other?['last_active_at']),
      otherRating: ((other?['rating_count'] as num?) ?? 0) > 0
          ? (other?['rating_avg'] as num?)?.toDouble()
          : null,
      lastMessageAt: _time(last?['created_at']),
      createdAt: _time(row['created_at']),
      lastKind: last?['kind'] as String?,
      lastBody: last?['body'] as String?,
      lastWage: (last?['offered_wage'] as num?)?.toInt(),
      lastFromMe: last?['sender_id'] == userId,
    );
  }

  @override
  Stream<List<ChatMessage>> messages(String threadId) => _client
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('thread_id', threadId)
      .order('created_at', ascending: true)
      .map(
        (rows) => [
          for (final row in rows)
            ChatMessage(
              id: row['id'] as String,
              senderId: row['sender_id'] as String,
              kind: row['kind'] as String,
              body: row['body'] as String? ?? '',
              offeredWage: (row['offered_wage'] as num?)?.toInt(),
              offerStatus: row['offer_status'] as String?,
              voicePath: row['voice_path'] as String?,
              createdAt: _time(row['created_at']),
              readAt: _time(row['read_at']),
            ),
        ],
      );

  static DateTime? _time(Object? value) =>
      value is String ? DateTime.tryParse(value)?.toLocal() : null;

  @override
  Future<void> sendText(String threadId, String text) async {
    try {
      await _client.from('messages').insert({
        'thread_id': threadId,
        'sender_id': userId,
        'kind': 'text',
        'body': text,
        'client_message_id': uuidV4(),
      });
    } on PostgrestException catch (e) {
      throw ActionException(e.message);
    }
  }

  @override
  Future<void> sendVoice(String threadId, String filePath) async {
    final id = uuidV4();
    final path = '$threadId/$id.m4a';
    try {
      await _client.storage
          .from('chat-voice')
          .upload(
            path,
            File(filePath),
            fileOptions: const FileOptions(contentType: 'audio/mp4'),
          );
      await _client.from('messages').insert({
        'thread_id': threadId,
        'sender_id': userId,
        'kind': 'voice',
        'voice_path': path,
        'client_message_id': id,
      });
    } on StorageException catch (e) {
      throw ActionException(e.message);
    } on PostgrestException catch (e) {
      throw ActionException(e.message);
    }
  }

  @override
  Future<String?> voiceUrl(String voicePath) async {
    try {
      return await _client.storage
          .from('chat-voice')
          .createSignedUrl(voicePath, 600);
    } on StorageException {
      return null;
    }
  }

  @override
  Future<void> offerWage(String threadId, int amount) => _rpc('offer_wage', {
    'p_thread_id': threadId,
    'p_amount': amount,
    'p_client_message_id': uuidV4(),
  });

  @override
  Future<void> answerOffer(String messageId, {required bool accept}) => _rpc(
    'answer_wage_offer',
    {'p_message_id': messageId, 'p_accept': accept},
  );

  @override
  Future<void> markRead(String threadId) =>
      _rpc('mark_thread_read', {'p_thread_id': threadId});

  @override
  Future<int?> negotiatedWage(String jobId) async {
    final row = await _client
        .from('messages')
        .select('offered_wage, chat_threads!inner(job_id, worker_id)')
        .eq('chat_threads.job_id', jobId)
        .eq('chat_threads.worker_id', userId)
        .eq('kind', 'wage_offer')
        .eq('offer_status', 'accepted')
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return (row?['offered_wage'] as num?)?.toInt();
  }

  @override
  Future<Set<String>> unreadThreadIds() async {
    // RLS keeps this to my own threads.
    final rows = await _client
        .from('messages')
        .select('thread_id')
        .neq('sender_id', userId)
        .isFilter('read_at', null)
        .limit(500);
    return {for (final row in rows) row['thread_id'] as String};
  }
}
