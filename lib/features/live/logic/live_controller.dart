import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/live_audio.dart';
import '../data/live_session_repository.dart';
import '../data/live_socket.dart';
import 'live_transcript.dart';

enum LivePhase { connecting, listening, aiSpeaking, finishing, failed }

class LiveState {
  const LiveState({
    this.phase = LivePhase.connecting,
    this.aiCaption = '',
    this.userCaption = '',
    this.failure,
    this.transcript = '',
    this.hasUserSpeech = false,
  });

  final LivePhase phase;

  /// What the AI is saying in the current turn.
  final String aiCaption;

  /// What the user is saying in the current turn.
  final String userCaption;
  final LiveFailure? failure;

  /// The conversation so far, as sent to extraction.
  final String transcript;

  /// Whether [transcript] holds anything the user said, so it is worth
  /// keeping when the session fails.
  final bool hasUserSpeech;

  LiveState copyWith({
    LivePhase? phase,
    String? aiCaption,
    String? userCaption,
    LiveFailure? failure,
    String? transcript,
    bool? hasUserSpeech,
  }) => LiveState(
    phase: phase ?? this.phase,
    aiCaption: aiCaption ?? this.aiCaption,
    userCaption: userCaption ?? this.userCaption,
    failure: failure ?? this.failure,
    transcript: transcript ?? this.transcript,
    hasUserSpeech: hasUserSpeech ?? this.hasUserSpeech,
  );
}

/// Longest a Live session may run before it finishes itself. Kept under
/// Gemini's ~10 minute connection lifetime so the app finishes first.
final liveMaxSessionProvider = Provider<Duration>(
  (ref) => const Duration(minutes: 9),
);

final liveControllerProvider = NotifierProvider.autoDispose
    .family<LiveController, LiveState, LiveFeature>(LiveController.new);

/// One Gemini Live voice conversation. The result is a transcript for the
/// feature's extraction; no audio is kept.
class LiveController extends Notifier<LiveState> {
  LiveController(this.feature);

  final LiveFeature feature;

  final _transcript = LiveTranscript();
  LiveAudio? _audio;
  LiveSocket? _socket;
  StreamSubscription<LiveEvent>? _events;
  Timer? _limit;
  Future<String?>? _finish;
  bool _started = false;
  bool _stopped = false;
  bool _aiTurnOpen = false;
  bool _userTurnOpen = false;

  @override
  LiveState build() {
    ref.onDispose(() => unawaited(_teardown()));
    return const LiveState();
  }

  bool get _active =>
      state.phase == LivePhase.listening || state.phase == LivePhase.aiSpeaking;

  /// Checks the mic first so a denied mic spends no quota, then opens the
  /// session and starts listening.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    final audio = _audio = ref.read(liveAudioProvider)();
    if (!await audio.hasMicPermission()) {
      return _fail(LiveFailure.micDenied);
    }
    if (_stopped) return;

    final LiveTicket ticket;
    try {
      ticket = await ref.read(liveSessionRepositoryProvider).start(feature);
    } on LiveException catch (e) {
      return _fail(e.failure);
    }
    if (_stopped) return;

    final socket = _socket = ref.read(liveSocketProvider)();
    try {
      await socket.connect(ticket);
    } on Object {
      return _fail(LiveFailure.unavailable);
    }
    if (_stopped) return _teardown();

    _events = socket.events.listen(_onEvent);
    if (!await audio.startMic(socket.sendAudio)) {
      // Permission was granted above, so this is a device failure.
      return _fail(LiveFailure.unavailable);
    }
    if (_stopped) {
      // Cancelled while the mic was starting.
      await audio.stopMic();
      return;
    }
    state = state.copyWith(phase: LivePhase.listening);
    _limit = Timer(ref.read(liveMaxSessionProvider), () => unawaited(finish()));
  }

  void _onEvent(LiveEvent event) {
    // The socket can drop while the mic is still starting (phase connecting).
    if (event is Closed && !_stopped && _finish == null) {
      unawaited(_fail(LiveFailure.unavailable));
      return;
    }
    if (!_active) return;
    switch (event) {
      case SetupComplete():
        break; // Handled by the socket.
      case GoAway():
        // The server will drop the connection soon: keep what was said.
        unawaited(finish());
      case AiAudio(:final pcm24k):
        _userTurnOpen = false;
        unawaited(_audio?.play(pcm24k).catchError((Object _) {}));
        if (state.phase != LivePhase.aiSpeaking) {
          state = state.copyWith(phase: LivePhase.aiSpeaking);
        }
      case UserSaid(:final text):
        _transcript.user(text);
        final caption = _userTurnOpen ? state.userCaption + text : text;
        _userTurnOpen = true;
        _aiTurnOpen = false;
        state = state.copyWith(
          userCaption: _caption(caption),
          transcript: _transcript.render(),
          hasUserSpeech: _transcript.hasUserSpeech,
        );
      case AiSaid(:final text):
        _transcript.ai(text);
        final caption = _aiTurnOpen ? state.aiCaption + text : text;
        _aiTurnOpen = true;
        _userTurnOpen = false;
        state = state.copyWith(
          aiCaption: _caption(caption),
          transcript: _transcript.render(),
        );
      case TurnComplete():
        _aiTurnOpen = false;
        state = state.copyWith(phase: LivePhase.listening);
      case Interrupted():
        _aiTurnOpen = false;
        unawaited(_audio?.flush().catchError((Object _) {}));
        state = state.copyWith(phase: LivePhase.listening);
      case Closed():
        unawaited(_fail(LiveFailure.unavailable));
    }
  }

  // Collapses whitespace and drops leading spaces; a trailing space is kept
  // so the next fragment joins cleanly.
  static String _caption(String text) =>
      text.replaceAll(RegExp(r'\s+'), ' ').trimLeft();

  /// Ends the conversation. Returns the transcript, or null when the user
  /// said nothing. Safe to call again (e.g. after the time limit fired).
  Future<String?> finish() => _finish ??= _doFinish();

  Future<String?> _doFinish() async {
    if (state.phase != LivePhase.failed) {
      state = state.copyWith(
        phase: LivePhase.finishing,
        transcript: _transcript.render(),
      );
    }
    await _teardown();
    return _transcript.hasUserSpeech ? _transcript.render() : null;
  }

  /// Leaves without a result.
  Future<void> cancel() => _teardown();

  Future<void> _fail(LiveFailure failure) async {
    if (ref.mounted) {
      state = state.copyWith(phase: LivePhase.failed, failure: failure);
    }
    await _teardown();
  }

  Future<void> _teardown() async {
    if (_stopped) return;
    _stopped = true;
    _limit?.cancel();
    final audio = _audio;
    final socket = _socket;
    final events = _events;
    _events = null;
    try {
      await audio?.stopMic();
    } on Object {
      // Best effort: the session is ending anyway.
    }
    try {
      await socket?.close();
    } on Object {
      // Best effort.
    }
    await events?.cancel();
    try {
      await audio?.dispose();
    } on Object {
      // Best effort.
    }
  }
}
