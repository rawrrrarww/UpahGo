import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Small on-device store (PRD Bab 10, jaringan lemah): the last job lists
/// and profile for offline reading, and chat messages waiting for signal.
/// Never holds KTP data or tokens.
abstract class OfflineStore {
  Future<Object?> read(String key);
  Future<void> write(String key, Object? value);

  Future<List<QueuedMessage>> queued();
  Future<void> enqueue(QueuedMessage message);
  Future<void> dequeue(String clientMessageId);
}

class QueuedMessage {
  const QueuedMessage({
    required this.clientMessageId,
    required this.threadId,
    required this.body,
  });

  final String clientMessageId;
  final String threadId;
  final String body;
}

class SqfliteOfflineStore implements OfflineStore {
  Database? _db;

  Future<Database> get _open async => _db ??= await openDatabase(
    p.join(await getDatabasesPath(), 'upahgo_cache.db'),
    version: 1,
    onCreate: (db, _) async {
      await db.execute(
        'create table cache (key text primary key, value text not null)',
      );
      await db.execute(
        'create table outbox (client_message_id text primary key, '
        'thread_id text not null, body text not null, created_at integer not null)',
      );
    },
  );

  @override
  Future<Object?> read(String key) async {
    final rows = await (await _open).query(
      'cache',
      where: 'key = ?',
      whereArgs: [key],
    );
    return rows.isEmpty ? null : jsonDecode(rows.first['value']! as String);
  }

  @override
  Future<void> write(String key, Object? value) async {
    await (await _open).insert('cache', {
      'key': key,
      'value': jsonEncode(value),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<QueuedMessage>> queued() async {
    final rows = await (await _open).query('outbox', orderBy: 'created_at');
    return [
      for (final r in rows)
        QueuedMessage(
          clientMessageId: r['client_message_id']! as String,
          threadId: r['thread_id']! as String,
          body: r['body']! as String,
        ),
    ];
  }

  @override
  Future<void> enqueue(QueuedMessage message) async {
    await (await _open).insert('outbox', {
      'client_message_id': message.clientMessageId,
      'thread_id': message.threadId,
      'body': message.body,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  @override
  Future<void> dequeue(String clientMessageId) async {
    await (await _open).delete(
      'outbox',
      where: 'client_message_id = ?',
      whereArgs: [clientMessageId],
    );
  }
}

/// In-memory store for tests.
class MemoryOfflineStore implements OfflineStore {
  final _cache = <String, Object?>{};
  final _outbox = <QueuedMessage>[];

  @override
  Future<Object?> read(String key) async => _cache[key];

  @override
  Future<void> write(String key, Object? value) async => _cache[key] = value;

  @override
  Future<List<QueuedMessage>> queued() async => [..._outbox];

  @override
  Future<void> enqueue(QueuedMessage message) async => _outbox.add(message);

  @override
  Future<void> dequeue(String clientMessageId) async =>
      _outbox.removeWhere((m) => m.clientMessageId == clientMessageId);
}

final offlineStoreProvider = Provider<OfflineStore>(
  (ref) => SqfliteOfflineStore(),
);

/// True for "no signal" failures (as opposed to the server saying no).
/// package:http's ClientException is matched by name: http is not a direct
/// dependency.
bool isOfflineError(Object error) =>
    error is SocketException ||
    error is TimeoutException ||
    error is HandshakeException ||
    error.runtimeType.toString() == 'ClientException';
