import 'package:supabase_flutter/supabase_flutter.dart';

import '../logic/onboarding_draft.dart';

/// A line of the chat transcript.
class ChatLine {
  const ChatLine(this.text, {required this.fromUser});
  final String text;
  final bool fromUser;

  Map<String, dynamic> toJson() => {'text': text, 'user': fromUser};

  static ChatLine fromJson(Map<String, dynamic> json) => ChatLine(
    json['text'] as String? ?? '',
    fromUser: json['user'] as bool? ?? false,
  );
}

class SavedConversation {
  const SavedConversation({
    required this.step,
    required this.lines,
    required this.draft,
    required this.consented,
  });
  final OnboardingStep step;
  final List<ChatLine> lines;
  final OnboardingDraft draft;
  final bool consented;
}

class Extraction {
  const Extraction({this.skills = const [], this.experiences = const []});
  final List<String> skills;
  final List<DraftExperience> experiences;
  bool get isEmpty => skills.isEmpty && experiences.isEmpty;
}

enum ExtractionFailure { dailyLimit, unavailable }

class ExtractionException implements Exception {
  const ExtractionException(this.failure);
  final ExtractionFailure failure;

  @override
  String toString() => 'ExtractionException($failure)';
}

abstract class OnboardingRepository {
  Future<bool> isOnboarded();

  /// The saved conversation, or null when it never started.
  Future<SavedConversation?> load();

  /// Name already on the profile (from the KTP for verified users).
  Future<String> profileName();

  /// The saved profile as an editable draft, for "Ubah profil". Leaves out
  /// what save_profile keeps on its own (verified skills, portfolio
  /// projects with photos, certificates with a file) so saving the draft
  /// never duplicates them. The home point is left out too: save_profile
  /// keeps it when no new point is sent.
  Future<OnboardingDraft> savedProfile();

  Future<void> saveConversation(SavedConversation conversation);
  Future<Extraction> extract(String answer, List<String> knownSkills);

  /// The whole profile from a Gemini Live voice transcript.
  Future<OnboardingDraft> extractTranscript(String transcript);
  Future<void> saveProfile(OnboardingDraft draft);
}

class SupabaseOnboardingRepository implements OnboardingRepository {
  SupabaseOnboardingRepository(this._client);

  final SupabaseClient _client;

  /// The free model can take 15 s; the server gives up at 30 s per call.
  static const _extractTimeout = Duration(seconds: 40);

  String get _userId => _client.auth.currentUser!.id;

  @override
  Future<bool> isOnboarded() async {
    final row = await _client
        .from('profiles')
        .select('onboarded_at')
        .eq('id', _userId)
        .single();
    return row['onboarded_at'] != null;
  }

  @override
  Future<String> profileName() async {
    final row = await _client
        .from('profiles')
        .select('full_name')
        .eq('id', _userId)
        .single();
    return row['full_name'] as String? ?? '';
  }

  @override
  Future<OnboardingDraft> savedProfile() async {
    final row = await _client
        .from('profiles')
        .select(
          'full_name, district_name, about, education_level, '
          'skills(name, source), '
          'experiences(title, description, duration_months, '
          'verified_by_upahgo, photo_paths, created_at), '
          'certifications(name, file_path)',
        )
        .eq('id', _userId)
        .single();
    final level = row['education_level'];
    final experiences =
        (row['experiences'] as List)
            .cast<Map<String, dynamic>>()
            .where(
              (e) =>
                  e['verified_by_upahgo'] != true &&
                  (e['photo_paths'] as List).isEmpty,
            )
            .toList()
          ..sort(
            (a, b) => (a['created_at'] as String).compareTo(
              b['created_at'] as String,
            ),
          );
    return OnboardingDraft(
      fullName: row['full_name'] as String? ?? '',
      districtName: row['district_name'] as String? ?? '',
      about: row['about'] as String? ?? '',
      educationLevel: educationLevels.contains(level) ? level as String : null,
      skills: [
        for (final s in (row['skills'] as List).cast<Map<String, dynamic>>())
          if (s['source'] != 'verified') DraftSkill.fromJson(s),
      ],
      experiences: experiences.map(DraftExperience.fromJson).toList(),
      certifications: [
        for (final c
            in (row['certifications'] as List).cast<Map<String, dynamic>>())
          if (c['file_path'] == null) c['name'] as String,
      ],
    );
  }

  @override
  Future<SavedConversation?> load() async {
    final row = await _client
        .from('ai_conversations')
        .select('step, messages, draft, consented_at')
        .eq('user_id', _userId)
        .eq('feature', 'profile')
        .maybeSingle();
    if (row == null) return null;
    return SavedConversation(
      step:
          OnboardingStep.values.asNameMap()[row['step']] ?? OnboardingStep.name,
      lines: (row['messages'] as List)
          .cast<Map<String, dynamic>>()
          .map(ChatLine.fromJson)
          .toList(),
      draft: OnboardingDraft.fromJson(row['draft'] as Map<String, dynamic>),
      consented: row['consented_at'] != null,
    );
  }

  @override
  Future<void> saveConversation(SavedConversation conversation) async {
    await _client.from('ai_conversations').upsert({
      'user_id': _userId,
      'feature': 'profile',
      'step': conversation.step.name,
      'messages': [for (final l in conversation.lines) l.toJson()],
      'draft': conversation.draft.toJson(),
      // Left untouched when false, so an earlier consent is not erased.
      if (conversation.consented)
        'consented_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id,feature');
  }

  @override
  Future<Extraction> extract(String answer, List<String> knownSkills) async {
    try {
      final response = await _client.functions
          .invoke(
            'profile-extract',
            body: {'answer': answer, 'known_skills': knownSkills},
          )
          .timeout(_extractTimeout);
      final data = response.data as Map<String, dynamic>;
      return Extraction(
        skills: (data['skills'] as List).cast<String>(),
        experiences: (data['experiences'] as List)
            .cast<Map<String, dynamic>>()
            .map(DraftExperience.fromJson)
            .toList(),
      );
    } on FunctionException catch (e) {
      throw ExtractionException(
        e.status == 429
            ? ExtractionFailure.dailyLimit
            : ExtractionFailure.unavailable,
      );
    } on Object {
      throw const ExtractionException(ExtractionFailure.unavailable);
    }
  }

  @override
  Future<OnboardingDraft> extractTranscript(String transcript) async {
    try {
      final response = await _client.functions
          .invoke('profile-extract', body: {'transcript': transcript})
          .timeout(_extractTimeout);
      final data = response.data as Map<String, dynamic>;
      final level = data['education_level'];
      return OnboardingDraft(
        districtName: data['district_name'] as String? ?? '',
        about: data['about'] as String? ?? '',
        educationLevel: educationLevels.contains(level)
            ? level as String
            : null,
        skills: [
          for (final name in (data['skills'] as List).cast<String>())
            DraftSkill(name, fromChatbot: true),
        ],
        experiences: (data['experiences'] as List)
            .cast<Map<String, dynamic>>()
            .map(DraftExperience.fromJson)
            .toList(),
        certifications: ((data['certifications'] as List?) ?? const [])
            .cast<String>(),
      );
    } on FunctionException catch (e) {
      throw ExtractionException(
        e.status == 429
            ? ExtractionFailure.dailyLimit
            : ExtractionFailure.unavailable,
      );
    } on Object {
      throw const ExtractionException(ExtractionFailure.unavailable);
    }
  }

  @override
  Future<void> saveProfile(OnboardingDraft draft) async {
    await _client.rpc(
      'save_profile',
      params: {
        'p_full_name': draft.fullName,
        'p_district_name': draft.districtName,
        'p_latitude': draft.location?.latitude,
        'p_longitude': draft.location?.longitude,
        'p_about': draft.about,
        'p_education_level': draft.educationLevel ?? '',
        'p_skills': [for (final s in draft.skills) s.toJson()],
        'p_experiences': [for (final e in draft.experiences) e.toJson()],
        'p_certifications': [
          for (final name in draft.certifications) {'name': name},
        ],
      },
    );
  }
}
