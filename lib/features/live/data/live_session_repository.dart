import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

/// Which AI flow a Live voice session serves.
enum LiveFeature {
  profile('profile'),
  jobPost('job_post'),
  portfolio('portfolio'),
  summary('summary');

  const LiveFeature(this.wire);

  /// The name the live-session Edge Function expects.
  final String wire;
}

enum LiveFailure { consentRequired, dailyLimit, micDenied, unavailable }

class LiveException implements Exception {
  const LiveException(this.failure);
  final LiveFailure failure;

  @override
  String toString() => 'LiveException($failure)';
}

/// A short-lived Gemini token for one session; the API key never leaves the
/// server.
class LiveTicket {
  const LiveTicket({required this.token, required this.model});
  final String token;
  final String model;
}

abstract class LiveSessionRepository {
  /// Spends one AI quota unit and returns a token for one Live session.
  Future<LiveTicket> start(LiveFeature feature);
}

class SupabaseLiveSessionRepository implements LiveSessionRepository {
  SupabaseLiveSessionRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<LiveTicket> start(LiveFeature feature) async {
    try {
      final res = await _client.functions
          .invoke('live-session', body: {'feature': feature.wire})
          .timeout(const Duration(seconds: 20));
      final data = res.data as Map<String, dynamic>;
      return LiveTicket(
        token: data['token'] as String,
        model: data['model'] as String,
      );
    } on FunctionException catch (e) {
      throw LiveException(switch (e.status) {
        403 => LiveFailure.consentRequired,
        429 => LiveFailure.dailyLimit,
        _ => LiveFailure.unavailable,
      });
    } on Object {
      throw const LiveException(LiveFailure.unavailable);
    }
  }
}

final liveSessionRepositoryProvider = Provider<LiveSessionRepository>(
  (ref) => SupabaseLiveSessionRepository(ref.watch(supabaseClientProvider)),
);
