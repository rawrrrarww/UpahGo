import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/ai_consent.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../jobs/logic/job_listing.dart';
import '../logic/cv_builder.dart';

enum AiCvFailure { consentRequired, dailyLimit, unavailable }

class AiCvException implements Exception {
  const AiCvException(this.failure);
  final AiCvFailure failure;

  @override
  String toString() => 'AiCvException($failure)';
}

/// What the AI suggests; every skill and experience is one of the user's own
/// (checked again in the cv-summary function).
class AiCv {
  const AiCv({
    required this.summary,
    this.skills = const [],
    this.experiences = const [],
  });

  final String summary;
  final List<String> skills;
  final List<String> experiences;

  /// The CV with the AI summary and the AI order; items the AI left out stay
  /// after the chosen ones, so nothing of the user's is lost.
  Cv applyTo(Cv cv) {
    List<T> ordered<T>(List<T> items, String Function(T) key, List<String> by) {
      final picked = [
        for (final k in by) ...items.where((i) => key(i) == k).take(1),
      ];
      return [...picked, ...items.where((i) => !picked.contains(i))];
    }

    return cv.copyWith(
      summary: summary,
      skills: ordered(cv.skills, (s) => s, skills),
      experiences: ordered(cv.experiences, (e) => e.title, experiences),
    );
  }
}

/// F-AI-03 through the cv-summary Edge Function (XKiro). Uses the profile AI
/// consent from onboarding.
abstract class AiCvRepository {
  Future<AiCv> improve(CvSource source, JobListing job);

  /// A polite CV summary from a Gemini Live voice transcript (max 600
  /// characters), using only what the user said.
  Future<String> rewriteSummary(String transcript);
  Future<bool> hasConsent();
  Future<void> giveConsent();
}

class SupabaseAiCvRepository implements AiCvRepository {
  SupabaseAiCvRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<AiCv> improve(CvSource source, JobListing job) async {
    try {
      final res = await _client.functions
          .invoke(
            'cv-summary',
            body: {
              'job': {
                'title': job.title,
                'description': job.description,
                'tasks': job.responsibilities,
                'requirements': job.qualifications,
              },
              'profile': {
                'about': source.about,
                'education': source.educationLevel ?? '',
                'skills': source.skills,
                'experiences': [for (final e in source.experiences) e.title],
                'certifications': source.certifications,
              },
            },
          )
          .timeout(const Duration(seconds: 40));
      final data = res.data as Map<String, dynamic>;
      return AiCv(
        summary: data['summary'] as String,
        skills: ((data['skills'] as List?) ?? const []).cast<String>(),
        experiences: ((data['experiences'] as List?) ?? const [])
            .cast<String>(),
      );
    } on FunctionException catch (e) {
      throw AiCvException(switch (e.status) {
        403 => AiCvFailure.consentRequired,
        429 => AiCvFailure.dailyLimit,
        _ => AiCvFailure.unavailable,
      });
    } on Object {
      throw const AiCvException(AiCvFailure.unavailable);
    }
  }

  @override
  Future<String> rewriteSummary(String transcript) async {
    try {
      final res = await _client.functions
          .invoke('summary-rewrite', body: {'transcript': transcript})
          .timeout(const Duration(seconds: 40));
      final data = res.data as Map<String, dynamic>;
      return data['summary'] as String;
    } on FunctionException catch (e) {
      throw AiCvException(switch (e.status) {
        403 => AiCvFailure.consentRequired,
        429 => AiCvFailure.dailyLimit,
        _ => AiCvFailure.unavailable,
      });
    } on Object {
      throw const AiCvException(AiCvFailure.unavailable);
    }
  }

  @override
  Future<bool> hasConsent() => hasProfileAiConsent(_client);

  @override
  Future<void> giveConsent() => giveProfileAiConsent(_client);
}

final aiCvRepositoryProvider = Provider<AiCvRepository>(
  (ref) => SupabaseAiCvRepository(ref.watch(supabaseClientProvider)),
);
