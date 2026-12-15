import 'package:supabase_flutter/supabase_flutter.dart';

/// The "profile" AI consent (onboarding, CV, portfolio, and their voice chat)
/// lives in `ai_conversations`, one row per user and feature.
Future<bool> hasProfileAiConsent(SupabaseClient client) async {
  final row = await client
      .from('ai_conversations')
      .select('consented_at')
      .eq('user_id', client.auth.currentUser!.id)
      .eq('feature', 'profile')
      .maybeSingle();
  return row?['consented_at'] != null;
}

Future<void> giveProfileAiConsent(SupabaseClient client) async {
  await client.from('ai_conversations').upsert({
    'user_id': client.auth.currentUser!.id,
    'feature': 'profile',
    'consented_at': DateTime.now().toUtc().toIso8601String(),
  }, onConflict: 'user_id,feature');
}
