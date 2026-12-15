import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// What a tapped push carries (see supabase/functions/send-push).
class PushTap {
  const PushTap({required this.kind, this.jobId, this.threadId});

  factory PushTap.fromMessage(RemoteMessage m) => PushTap(
    kind: m.data['kind'] as String? ?? '',
    jobId: m.data['job_id'] as String?,
    threadId: m.data['thread_id'] as String?,
  );

  final String kind;
  final String? jobId;
  final String? threadId;
}

/// FCM device registration (PRD 7.8). The server sends the pushes; the app
/// only hands over its token and reacts to taps.
abstract class PushRepository {
  /// Asks for permission (Android 13+) and stores this phone's token for the
  /// signed-in user. Safe to call again.
  Future<void> register();

  /// Stores new tokens after the first one (app data cleared, rotation).
  Stream<void> tokenRefreshes();

  /// Removes this phone's token, while still signed in.
  Future<void> unregister();

  /// Pushes tapped while the app was in the background.
  Stream<PushTap> taps();

  /// The push that opened the app from closed, if any.
  Future<PushTap?> launchTap();
}

class FirebasePushRepository implements PushRepository {
  FirebasePushRepository(this._client);

  final SupabaseClient _client;

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  Future<void> _save(String token) =>
      _client.rpc<void>('register_device_token', params: {'p_token': token});

  @override
  Future<void> register() async {
    final settings = await _fcm.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) return;
    final token = await _fcm.getToken();
    if (token != null) await _save(token);
  }

  @override
  Stream<void> tokenRefreshes() => _fcm.onTokenRefresh.asyncMap(_save);

  @override
  Future<void> unregister() async {
    final token = await _fcm.getToken();
    if (token == null) return;
    await _client.rpc<void>(
      'unregister_device_token',
      params: {'p_token': token},
    );
  }

  @override
  Stream<PushTap> taps() =>
      FirebaseMessaging.onMessageOpenedApp.map(PushTap.fromMessage);

  @override
  Future<PushTap?> launchTap() async {
    final m = await _fcm.getInitialMessage();
    return m == null ? null : PushTap.fromMessage(m);
  }
}
