import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/offline/offline_store.dart';
import '../../../core/supabase/supabase_client_provider.dart';

/// Sends a text message with a client-generated id, so a message retried
/// from the offline outbox is stored once (messages.client_message_id is
/// unique).
class ChatOutbox {
  ChatOutbox(this._client);

  final SupabaseClient _client;

  Future<void> sendOrThrow(QueuedMessage m) async {
    await _client.from('messages').insert({
      'thread_id': m.threadId,
      'sender_id': _client.auth.currentUser!.id,
      'kind': 'text',
      'body': m.body,
      'client_message_id': m.clientMessageId,
    });
  }

  /// True when the message is on the server (sent now or earlier).
  Future<bool> send(QueuedMessage m) async {
    try {
      await sendOrThrow(m);
      return true;
    } on PostgrestException catch (e) {
      // 23505: already stored by an earlier attempt.
      return e.code == '23505';
    } catch (_) {
      return false;
    }
  }
}

final chatOutboxProvider = Provider<ChatOutbox>(
  (ref) => ChatOutbox(ref.watch(supabaseClientProvider)),
);
