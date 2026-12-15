import 'package:supabase_flutter/supabase_flutter.dart';

/// One in-app notification (PRD 7.8). Words are chosen in the app from
/// [kind] and [params]; the database stores no display text.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.createdAt,
    this.jobId,
    this.params = const {},
    this.read = false,
  });

  factory AppNotification.fromRow(Map<String, dynamic> row) => AppNotification(
    id: row['id'] as String,
    kind: row['kind'] as String,
    jobId: row['job_id'] as String?,
    params: (row['params'] as Map?)?.cast<String, dynamic>() ?? const {},
    read: row['read_at'] != null,
    createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
  );

  final String id;
  final String kind;
  final String? jobId;
  final Map<String, dynamic> params;
  final bool read;
  final DateTime createdAt;
}

abstract class NotificationsRepository {
  Stream<List<AppNotification>> watch();
  Future<void> markAllRead();
}

class SupabaseNotificationsRepository implements NotificationsRepository {
  SupabaseNotificationsRepository(this._client);

  final SupabaseClient _client;

  String get _userId => _client.auth.currentUser!.id;

  @override
  Stream<List<AppNotification>> watch() => _client
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('user_id', _userId)
      .order('created_at', ascending: false)
      .limit(100)
      .map((rows) => rows.map(AppNotification.fromRow).toList());

  @override
  Future<void> markAllRead() async {
    await _client
        .from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('user_id', _userId)
        .isFilter('read_at', null);
  }
}
