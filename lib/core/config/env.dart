/// Build-time configuration, injected with
/// `flutter run --dart-define-from-file=.env` (see `.env.example`).
///
/// Only public values belong here. The app holds the Supabase publishable
/// (anon) key and nothing else; service-role, Midtrans, and XKiro keys live
/// in Edge Function secrets.
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Google Sign-In web client ID (public), used as serverClientId.
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  /// Fails fast with a setup hint instead of a vague network error later.
  static void ensureConfigured() {
    final missing = [
      if (supabaseUrl.isEmpty) 'SUPABASE_URL',
      if (supabasePublishableKey.isEmpty) 'SUPABASE_PUBLISHABLE_KEY',
      if (googleWebClientId.isEmpty) 'GOOGLE_WEB_CLIENT_ID',
    ];
    if (missing.isNotEmpty) {
      throw StateError(
        'Missing build config: ${missing.join(', ')}. '
        'Copy .env.example to .env, fill it in, and run '
        '`flutter run --dart-define-from-file=.env`.',
      );
    }
  }
}
