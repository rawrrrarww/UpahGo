import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../data/job_post_repository.dart';
import 'job_photo_providers.dart';
import 'job_categories.dart';
import 'job_draft.dart';

final jobPostRepositoryProvider = Provider<JobPostRepository>(
  (ref) => SupabaseJobPostRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(jobPhotoStorageProvider),
  ),
);

/// Overridable clock for date checks.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

enum PostPhase { describe, consent, asking, preview, done }

enum PostNotice {
  nothingUnderstood,
  aiUnavailable,
  dailyLimit,
  rejected,
  restricted,
  startPast,
  photoFailed,
  failed,
}

class PostJobState {
  const PostJobState({
    this.phase = PostPhase.describe,
    this.draft = const JobDraft(),
    this.asking,
    this.suggestedGreen,
    this.busy = false,
    this.notice,
    this.outcome,
    this.jobId,
    this.findWorkers = false,
  });

  final PostPhase phase;
  final JobDraft draft;

  /// The missing field currently being asked.
  final JobField? asking;
  final JobCategory? suggestedGreen;
  final bool busy;
  final PostNotice? notice;
  final PublishOutcome? outcome;

  /// The posted job, once [phase] is done.
  final String? jobId;

  /// "Posting dan cari pekerja": open the matching workers after posting.
  final bool findWorkers;

  PostJobState copyWith({
    PostPhase? phase,
    JobDraft? draft,
    JobField? asking,
    JobCategory? suggestedGreen,
    bool? busy,
    PostNotice? notice,
    bool clearNotice = false,
    PublishOutcome? outcome,
    String? jobId,
    bool? findWorkers,
  }) => PostJobState(
    phase: phase ?? this.phase,
    draft: draft ?? this.draft,
    asking: asking ?? this.asking,
    suggestedGreen: suggestedGreen ?? this.suggestedGreen,
    busy: busy ?? this.busy,
    notice: clearNotice ? null : notice ?? this.notice,
    outcome: outcome ?? this.outcome,
    jobId: jobId ?? this.jobId,
    findWorkers: findWorkers ?? this.findWorkers,
  );
}

/// F-AI-07: free description, then one question per missing field, then an
/// editable preview. The preview doubles as the plain form fallback.
class PostJobController extends Notifier<PostJobState> {
  String _story = '';
  bool _storyIsTranscript = false;

  @override
  PostJobState build() => const PostJobState();

  JobPostRepository get _repository => ref.read(jobPostRepositoryProvider);
  DateTime get _now => ref.read(clockProvider)();

  /// Whether the posting AI consent is already given.
  Future<bool> hasConsent() async {
    try {
      return await _repository.hasAiConsent();
    } on Object {
      return false;
    }
  }

  /// Records the consent before a voice chat; false when it could not be
  /// saved (the screen then shows the usual failure notice).
  Future<bool> giveConsent() async {
    try {
      await _repository.giveAiConsent();
      return true;
    } on Object {
      if (ref.mounted) state = state.copyWith(notice: PostNotice.failed);
      return false;
    }
  }

  /// [fromVoice]: [story] is a Gemini Live transcript, not typed text.
  Future<void> describe(String story, {bool fromVoice = false}) async {
    final value = story.trim();
    if (value.isEmpty || state.busy) return;
    _story = value;
    _storyIsTranscript = fromVoice;
    state = state.copyWith(busy: true, clearNotice: true);
    bool consented;
    try {
      consented = await _repository.hasAiConsent();
    } on Object {
      consented = false;
    }
    if (!ref.mounted) return;
    if (!consented) {
      state = state.copyWith(busy: false, phase: PostPhase.consent);
      return;
    }
    await _extract();
  }

  Future<void> acceptConsent() async {
    state = state.copyWith(busy: true, clearNotice: true);
    try {
      await _repository.giveAiConsent();
    } on Object {
      if (ref.mounted) {
        state = state.copyWith(busy: false, notice: PostNotice.failed);
      }
      return;
    }
    if (ref.mounted) await _extract();
  }

  Future<void> _extract() async {
    try {
      final result = _storyIsTranscript
          ? await _repository.extractTranscript(_story)
          : await _repository.extract(_story);
      if (!ref.mounted) return;
      if (result.draft.title.isEmpty && result.suggestedGreen == null) {
        state = state.copyWith(
          busy: false,
          phase: PostPhase.describe,
          notice: PostNotice.nothingUnderstood,
        );
        return;
      }
      state = state.copyWith(
        busy: false,
        draft: result.draft,
        suggestedGreen: result.suggestedGreen,
      );
      _askNext();
    } on PostException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        busy: false,
        phase: PostPhase.describe,
        notice: e.failure == PostFailure.dailyLimit
            ? PostNotice.dailyLimit
            : PostNotice.aiUnavailable,
      );
    }
  }

  void _askNext() {
    final missing = state.draft.missing(_now);
    state = missing.isEmpty
        ? state.copyWith(phase: PostPhase.preview, clearNotice: true)
        : state.copyWith(
            phase: PostPhase.asking,
            asking: missing.first,
            clearNotice: true,
          );
  }

  /// "Lanjut" on a question; stays while the field is still invalid.
  void confirmField() {
    final field = state.asking;
    if (field == null || state.draft.isMissing(field, _now)) return;
    _askNext();
  }

  void openForm() =>
      state = state.copyWith(phase: PostPhase.preview, clearNotice: true);

  void edit(JobDraft draft) =>
      state = state.copyWith(draft: draft, clearNotice: true);

  Future<void> publish({bool autoFind = false}) async {
    if (state.busy || state.draft.missing(_now).isNotEmpty) return;
    state = state.copyWith(busy: true, clearNotice: true);
    try {
      final published = await _repository.publish(
        state.draft,
        autoFind: autoFind,
      );
      if (!ref.mounted) return;
      state = published.outcome == PublishOutcome.rejected
          ? state.copyWith(busy: false, notice: PostNotice.rejected)
          : state.copyWith(
              busy: false,
              phase: PostPhase.done,
              outcome: published.outcome,
              jobId: published.jobId,
              findWorkers: autoFind && published.jobId != null,
            );
    } on PostException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        busy: false,
        notice: switch (e.failure) {
          PostFailure.restricted => PostNotice.restricted,
          PostFailure.startPast => PostNotice.startPast,
          PostFailure.photoFailed => PostNotice.photoFailed,
          _ => PostNotice.failed,
        },
      );
    }
  }
}

final postJobControllerProvider =
    NotifierProvider.autoDispose<PostJobController, PostJobState>(
      PostJobController.new,
    );
