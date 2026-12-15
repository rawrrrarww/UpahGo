import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'live_session_repository.dart';

/// What the Gemini Live server says during a session.
sealed class LiveEvent {
  const LiveEvent();
}

/// The server accepted the setup. Consumed by the socket, never forwarded.
class SetupComplete extends LiveEvent {
  const SetupComplete();
}

/// A chunk of the AI's voice: PCM16 LE mono 24 kHz.
class AiAudio extends LiveEvent {
  const AiAudio(this.pcm24k);
  final Uint8List pcm24k;
}

/// A fragment of what the user said.
class UserSaid extends LiveEvent {
  const UserSaid(this.text);
  final String text;
}

/// A fragment of what the AI said.
class AiSaid extends LiveEvent {
  const AiSaid(this.text);
  final String text;
}

class TurnComplete extends LiveEvent {
  const TurnComplete();
}

/// The user talked over the AI; queued AI audio must be dropped.
class Interrupted extends LiveEvent {
  const Interrupted();
}

/// The server will end the connection soon (its lifetime is limited). The
/// session should finish gracefully with what it has. A [Closed] follows.
class GoAway extends LiveEvent {
  const GoAway();
}

/// The session is over: socket closed, server goAway, or an error. Emitted
/// exactly once.
class Closed extends LiveEvent {
  const Closed();
}

/// The Gemini Live WebSocket. One instance serves one session.
abstract class LiveSocket {
  /// Opens the socket and completes once the server confirms setup. Throws
  /// [LiveException] with [LiveFailure.unavailable] on failure.
  Future<void> connect(LiveTicket ticket);
  Stream<LiveEvent> get events;

  /// Sends PCM16 LE mono 16 kHz microphone audio.
  void sendAudio(Uint8List pcm16k);

  /// Tells the server the user stopped sending audio.
  void endAudio();
  Future<void> close();
}

/// A new socket per session, overridable in tests.
final liveSocketProvider = Provider<LiveSocket Function()>(
  (ref) => DartLiveSocket.new,
);

/// Thin adapter over `dart:io` [WebSocket]; protocol shapes only, no session
/// logic.
class DartLiveSocket implements LiveSocket {
  static const _endpoint =
      'wss://generativelanguage.googleapis.com/ws/'
      'google.ai.generativelanguage.v1beta.GenerativeService.'
      'BidiGenerateContentConstrained';
  static const _setupTimeout = Duration(seconds: 10);

  final _events = StreamController<LiveEvent>();
  WebSocket? _ws;
  StreamSubscription<dynamic>? _sub;
  Completer<void>? _ready;
  bool _closed = false;

  @override
  Stream<LiveEvent> get events => _events.stream;

  @override
  Future<void> connect(LiveTicket ticket) async {
    final ready = _ready = Completer<void>();
    // Failing before the await below must not surface as an uncaught error.
    ready.future.ignore();
    try {
      final uri = Uri.parse(_endpoint)
          .replace(queryParameters: {'access_token': ticket.token});
      final ws = _ws = await WebSocket.connect(uri.toString())
          .timeout(_setupTimeout);
      _sub = ws.listen(
        _onMessage,
        onError: (Object _) => _closeOnce(),
        onDone: _closeOnce,
        cancelOnError: true,
      );
      final model = ticket.model.startsWith('models/')
          ? ticket.model
          : 'models/${ticket.model}';
      ws.add(
        jsonEncode({
          'setup': {'model': model},
        }),
      );
      await ready.future.timeout(_setupTimeout);
    } on Object {
      await close();
      throw const LiveException(LiveFailure.unavailable);
    }
  }

  void _onMessage(dynamic data) {
    final Map<String, dynamic> msg;
    try {
      final text = data is String ? data : utf8.decode(data as List<int>);
      msg = jsonDecode(text) as Map<String, dynamic>;
    } on Object {
      return;
    }
    for (final event in parseServerMessage(msg)) {
      switch (event) {
        case SetupComplete():
          final ready = _ready;
          if (ready != null && !ready.isCompleted) ready.complete();
        case GoAway():
          _emit(event);
          _closeOnce();
        default:
          _emit(event);
      }
    }
  }

  void _emit(LiveEvent event) {
    if (!_closed) _events.add(event);
  }

  void _closeOnce() {
    if (_closed) return;
    _closed = true;
    final ready = _ready;
    if (ready != null && !ready.isCompleted) {
      ready.completeError(const LiveException(LiveFailure.unavailable));
    }
    _events.add(const Closed());
    unawaited(_events.close());
    unawaited(_ws?.close());
  }

  void _send(Map<String, dynamic> message) {
    final ws = _ws;
    if (_closed || ws == null || ws.readyState != WebSocket.open) return;
    ws.add(jsonEncode(message));
  }

  @override
  void sendAudio(Uint8List pcm16k) => _send({
    'realtimeInput': {
      'audio': {
        'data': base64Encode(pcm16k),
        'mimeType': 'audio/pcm;rate=16000',
      },
    },
  });

  @override
  void endAudio() => _send({
    'realtimeInput': {'audioStreamEnd': true},
  });

  @override
  Future<void> close() async {
    _closeOnce();
    await _sub?.cancel();
    _sub = null;
  }
}

/// Turns one decoded Gemini Live server message into events, in the order
/// the session should handle them: interrupted, transcriptions, audio, then
/// turnComplete. Unknown or malformed parts are skipped.
List<LiveEvent> parseServerMessage(Map<String, dynamic> msg) {
  if (msg.containsKey('setupComplete')) return const [SetupComplete()];
  if (msg.containsKey('goAway')) return const [GoAway()];
  final content = msg['serverContent'];
  if (content is! Map<String, dynamic>) return const [];
  final events = <LiveEvent>[];
  if (content['interrupted'] == true) events.add(const Interrupted());
  final heard = _transcriptionText(content['inputTranscription']);
  if (heard != null) events.add(UserSaid(heard));
  final said = _transcriptionText(content['outputTranscription']);
  if (said != null) events.add(AiSaid(said));
  final turn = content['modelTurn'];
  final parts = turn is Map ? turn['parts'] : null;
  if (parts is List) {
    for (final part in parts) {
      final inline = part is Map ? part['inlineData'] : null;
      final audio = inline is Map ? inline['data'] : null;
      if (audio is String && audio.isNotEmpty) {
        try {
          events.add(AiAudio(base64Decode(audio)));
        } on FormatException {
          // Skip a malformed part, keep the rest.
        }
      }
    }
  }
  if (content['turnComplete'] == true) events.add(const TurnComplete());
  return events;
}

String? _transcriptionText(Object? transcription) {
  final text = transcription is Map ? transcription['text'] : null;
  return text is String && text.isNotEmpty ? text : null;
}
