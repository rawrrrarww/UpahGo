import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/logic/auth_providers.dart';
import '../data/onboarding_repository.dart';
import 'onboarding_draft.dart';

final onboardingRepositoryProvider = Provider<OnboardingRepository>(
  (ref) => SupabaseOnboardingRepository(ref.watch(supabaseClientProvider)),
);

/// Whether the signed-in user finished F-AI-01; null when signed out.
class OnboardedNotifier extends AsyncNotifier<bool?> {
  @override
  Future<bool?> build() async {
    final user = await ref.watch(currentUserProvider.future);
    if (user == null) return null;
    return ref.watch(onboardingRepositoryProvider).isOnboarded();
  }

  void markDone() => state = const AsyncData(true);

  Future<void> retry() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }
}

final onboardedProvider = AsyncNotifierProvider<OnboardedNotifier, bool?>(
  OnboardedNotifier.new,
);

/// Texts the controller writes into the transcript, supplied by the UI so
/// that no user-facing string lives in logic.
class OnboardingTexts {
  const OnboardingTexts({required this.question, required this.skipped});
  final String Function(OnboardingStep step, OnboardingDraft draft) question;
  final String skipped;
}

enum OnboardingNotice {
  nothingUnderstood,
  aiUnavailable,
  dailyLimit,
  skillRequired,
  saveFailed,
}

class OnboardingState {
  const OnboardingState({
    this.step = OnboardingStep.name,
    this.lines = const [],
    this.draft = const OnboardingDraft(),
    this.consented = false,
    this.thinking = false,
    this.saving = false,
    this.notice,
    this.emptyTries = 0,
    this.failedTranscript,
  });

  final OnboardingStep step;
  final List<ChatLine> lines;
  final OnboardingDraft draft;
  final bool consented;

  /// Waiting for the AI.
  final bool thinking;
  final bool saving;
  final OnboardingNotice? notice;

  /// Answers the AI could not use at this step.
  final int emptyTries;

  /// A voice transcript whose extraction failed, kept so "Coba lagi" can
  /// re-send it without a new voice chat. Goes with the notice; never
  /// saved.
  final String? failedTranscript;

  OnboardingState copyWith({
    OnboardingStep? step,
    List<ChatLine>? lines,
    OnboardingDraft? draft,
    bool? consented,
    bool? thinking,
    bool? saving,
    OnboardingNotice? notice,
    bool clearNotice = false,
    int? emptyTries,
    String? failedTranscript,
  }) => OnboardingState(
    step: step ?? this.step,
    lines: lines ?? this.lines,
    draft: draft ?? this.draft,
    consented: consented ?? this.consented,
    thinking: thinking ?? this.thinking,
    saving: saving ?? this.saving,
    notice: clearNotice ? null : notice ?? this.notice,
    emptyTries: emptyTries ?? this.emptyTries,
    failedTranscript: clearNotice
        ? null
        : failedTranscript ?? this.failedTranscript,
  );
}

/// Drives the F-AI-01 conversation. The app asks the questions; the AI only
/// reads the free-text work story and extra skills.
class OnboardingController extends AsyncNotifier<OnboardingState> {
  OnboardingRepository get _repository =>
      ref.read(onboardingRepositoryProvider);

  @override
  Future<OnboardingState> build() async {
    final repository = ref.watch(onboardingRepositoryProvider);
    final saved = await repository.load();
    // After onboarding the profile tables are the truth: the conversation
    // may be missing (form fallback, seeded data) or older than the profile.
    if (await repository.isOnboarded()) {
      return OnboardingState(
        step: OnboardingStep.summary,
        lines: saved?.lines ?? const [],
        draft: await repository.savedProfile(),
        consented: saved?.consented ?? false,
      );
    }
    if (saved != null) {
      return OnboardingState(
        step: saved.step,
        lines: saved.lines,
        draft: saved.draft,
        consented: saved.consented,
      );
    }
    return OnboardingState(
      draft: OnboardingDraft(fullName: await repository.profileName()),
    );
  }

  OnboardingState get _current => state.requireValue;

  void _emit(OnboardingState next) => state = AsyncData(next);

  /// Keeps the conversation resumable; a lost save only costs a repeat.
  Future<void> _persist() async {
    final s = _current;
    try {
      await _repository.saveConversation(
        SavedConversation(
          step: s.step,
          lines: s.lines,
          draft: s.draft,
          consented: s.consented,
        ),
      );
    } on Object {
      // Offline: the in-memory conversation continues.
    }
  }

  OnboardingStep _after(OnboardingStep step) => switch (step) {
    OnboardingStep.district =>
      _current.consented ? OnboardingStep.experience : OnboardingStep.consent,
    OnboardingStep.summary => OnboardingStep.summary,
    _ => OnboardingStep.values[step.index + 1],
  };

  /// Records the question and [reply], then moves to the next turn.
  Future<void> _advance(
    OnboardingTexts texts,
    String reply,
    OnboardingDraft draft,
  ) async {
    final s = _current;
    _emit(
      s.copyWith(
        draft: draft,
        lines: [
          ...s.lines,
          ChatLine(texts.question(s.step, s.draft), fromUser: false),
          ChatLine(reply, fromUser: true),
        ],
        step: _after(s.step),
        clearNotice: true,
        emptyTries: 0,
      ),
    );
    await _persist();
  }

  Future<void> answerName(String name, OnboardingTexts texts) async {
    final value = name.trim();
    if (value.isEmpty) return;
    await _advance(texts, value, _current.draft.copyWith(fullName: value));
  }

  Future<void> answerDistrict(
    String district,
    OnboardingTexts texts, {
    GeoPoint? location,
  }) async {
    final value = district.trim();
    if (value.isEmpty) return;
    await _advance(
      texts,
      value,
      _current.draft.copyWith(districtName: value, location: location),
    );
  }

  /// Saves the AI consent without moving to another turn (used before a
  /// voice chat, which can start from the first turn).
  Future<void> recordConsent() async {
    _emit(_current.copyWith(consented: true));
    await _persist();
  }

  Future<void> acceptConsent(OnboardingTexts texts, String reply) async {
    await recordConsent();
    await _advance(texts, reply, _current.draft);
  }

  /// Fills the draft from a Gemini Live voice transcript and opens the
  /// summary. The name (from the KTP) and a GPS point are never replaced.
  Future<void> applyLive(String transcript) async {
    final value = transcript.trim();
    final s = _current;
    if (value.isEmpty || s.thinking) return;
    _emit(s.copyWith(thinking: true, clearNotice: true));

    try {
      final result = await _repository.extractTranscript(value);
      if (!ref.mounted) return;
      final now = _current.copyWith(thinking: false);
      if (result.districtName.trim().isEmpty &&
          result.skills.isEmpty &&
          result.experiences.isEmpty) {
        _emit(now.copyWith(notice: OnboardingNotice.nothingUnderstood));
        return;
      }
      final current = now.draft;
      final draft = current
          .addSkills(
            result.skills.map((k) => DraftSkill(k.name, fromChatbot: true)),
          )
          .copyWith(
            districtName: result.districtName.trim().isEmpty
                ? null
                : result.districtName.trim(),
            about: result.about.trim().isEmpty ? null : result.about.trim(),
            educationLevel: result.educationLevel,
            experiences: [...current.experiences, ...result.experiences],
            certifications: [
              ...current.certifications,
              ...result.certifications.where(
                (c) => !current.certifications.contains(c),
              ),
            ],
          );
      _emit(
        now.copyWith(
          draft: draft,
          step: OnboardingStep.summary,
          clearNotice: true,
        ),
      );
      await _persist();
    } on ExtractionException catch (e) {
      if (!ref.mounted) return;
      _emit(
        _current.copyWith(
          thinking: false,
          notice: e.failure == ExtractionFailure.dailyLimit
              ? OnboardingNotice.dailyLimit
              : OnboardingNotice.aiUnavailable,
          failedTranscript: e.failure == ExtractionFailure.dailyLimit
              ? null
              : value,
        ),
      );
    } on Object {
      if (!ref.mounted) return;
      _emit(
        _current.copyWith(
          thinking: false,
          notice: OnboardingNotice.aiUnavailable,
          failedTranscript: value,
        ),
      );
    }
  }

  /// Re-sends the voice transcript whose extraction failed.
  Future<void> retryLive() async {
    final transcript = _current.failedTranscript;
    if (transcript != null) await applyLive(transcript);
  }

  /// The work story (experience turn) or extra skills (skills turn).
  Future<void> answerWithAi(String answer, OnboardingTexts texts) async {
    final value = answer.trim();
    final s = _current;
    if (value.isEmpty || s.thinking) return;
    _emit(s.copyWith(thinking: true, clearNotice: true));

    try {
      final result = await _repository.extract(value, [
        for (final skill in s.draft.skills) skill.name,
      ]);
      if (!ref.mounted) return;
      final now = _current.copyWith(thinking: false);
      if (result.isEmpty) {
        // Ask again once, then offer the form (plan section 2).
        _emit(
          now.copyWith(
            notice: OnboardingNotice.nothingUnderstood,
            emptyTries: now.emptyTries + 1,
          ),
        );
        return;
      }
      final draft = now.draft
          .addSkills(result.skills.map((n) => DraftSkill(n, fromChatbot: true)))
          .copyWith(
            experiences: [...now.draft.experiences, ...result.experiences],
          );
      _emit(now);
      if (now.step == OnboardingStep.experience) {
        await _advance(texts, value, draft);
      } else {
        // Stay on skills so the user can check the chips.
        _emit(now.copyWith(draft: draft, clearNotice: true));
        await _persist();
      }
    } on ExtractionException catch (e) {
      if (!ref.mounted) return;
      _emit(
        _current.copyWith(
          thinking: false,
          notice: e.failure == ExtractionFailure.dailyLimit
              ? OnboardingNotice.dailyLimit
              : OnboardingNotice.aiUnavailable,
        ),
      );
    } on Object {
      // Any other failure (timeout, socket, bug) must still clear the busy
      // flag, or the answer bar stays disabled with no way forward.
      if (!ref.mounted) return;
      _emit(
        _current.copyWith(
          thinking: false,
          notice: OnboardingNotice.aiUnavailable,
        ),
      );
    }
  }

  Future<void> confirmSkills(OnboardingTexts texts) async {
    final draft = _current.draft;
    if (draft.skills.isEmpty) {
      _emit(_current.copyWith(notice: OnboardingNotice.skillRequired));
      return;
    }
    await _advance(texts, draft.skills.map((s) => s.name).join(', '), draft);
  }

  Future<void> answerAbout(String about, OnboardingTexts texts) async {
    final value = about.trim();
    if (value.isEmpty) return;
    await _advance(texts, value, _current.draft.copyWith(about: value));
  }

  Future<void> answerEducation(
    String level,
    String label,
    OnboardingTexts texts,
  ) => _advance(texts, label, _current.draft.copyWith(educationLevel: level));

  Future<void> answerCertification(String name, OnboardingTexts texts) async {
    final value = name.trim();
    if (value.isEmpty) return;
    await _advance(
      texts,
      value,
      _current.draft.copyWith(
        certifications: [..._current.draft.certifications, value],
      ),
    );
  }

  /// "Lewati dulu" for the optional turns.
  Future<void> skip(OnboardingTexts texts) =>
      _advance(texts, texts.skipped, _current.draft);

  /// "Isi lewat formulir": the summary screen is the plain form.
  Future<void> openForm() async {
    _emit(_current.copyWith(step: OnboardingStep.summary, clearNotice: true));
    await _persist();
  }

  /// Edits made on the summary form or the skill chips.
  void edit(OnboardingDraft draft) =>
      _emit(_current.copyWith(draft: draft, clearNotice: true));

  Future<bool> save() async {
    final s = _current;
    if (!s.draft.isComplete || s.saving) return false;
    _emit(s.copyWith(saving: true, clearNotice: true));
    try {
      await _repository.saveProfile(s.draft);
    } on Object {
      _emit(
        _current.copyWith(saving: false, notice: OnboardingNotice.saveFailed),
      );
      return false;
    }
    await _persist();
    if (!ref.mounted) return true;
    _emit(_current.copyWith(saving: false));
    ref.read(onboardedProvider.notifier).markDone();
    return true;
  }
}

final onboardingControllerProvider =
    AsyncNotifierProvider.autoDispose<OnboardingController, OnboardingState>(
      OnboardingController.new,
    );
