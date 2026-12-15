import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

/// Microphone in and AI voice out for a Live session. Nothing is stored.
abstract class LiveAudio {
  /// Asks for the microphone if needed; false when it is not allowed.
  Future<bool> hasMicPermission();

  /// Streams PCM16 LE mono 16 kHz chunks to [onChunk]. Returns false when
  /// the microphone is not allowed or cannot start.
  Future<bool> startMic(void Function(Uint8List) onChunk);
  Future<void> stopMic();

  /// Queues PCM16 LE mono 24 kHz audio for playback.
  Future<void> play(Uint8List pcm24k);

  /// Drops queued playback (the user talked over the AI).
  Future<void> flush();
  Future<void> dispose();
}

/// A new audio pair per session, overridable in tests.
final liveAudioProvider = Provider<LiveAudio Function()>(
  (ref) => DeviceLiveAudio.new,
);

/// Thin adapter over `record` (mic) and `flutter_pcm_sound` (speaker).
class DeviceLiveAudio implements LiveAudio {
  final _recorder = AudioRecorder();
  StreamSubscription<Uint8List>? _mic;
  Future<void>? _setup;

  @override
  Future<bool> hasMicPermission() async {
    try {
      return await _recorder.hasPermission();
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> startMic(void Function(Uint8List) onChunk) async {
    if (!await hasMicPermission()) return false;
    try {
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
          echoCancel: true,
          noiseSuppress: true,
          // Call mode lets the phone's echo canceller remove the AI voice
          // coming out of the speaker; otherwise the AI hears itself and
          // keeps interrupting its own turn.
          androidConfig: AndroidRecordConfig(
            audioSource: AndroidAudioSource.voiceCommunication,
            audioManagerMode: AudioManagerMode.modeInCommunication,
            speakerphone: true,
          ),
        ),
      );
      _mic = stream.listen(onChunk);
      // Warm the player so the AI's first words are not delayed.
      unawaited(_ensurePlayer().catchError((Object _) {}));
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> stopMic() async {
    await _mic?.cancel();
    _mic = null;
    try {
      await _recorder.stop();
    } on Object {
      // Stopping a recorder that never started is not an error.
    }
  }

  /// Every caller awaits the same setup, so no chunk is fed before the
  /// player exists (play is called per chunk without awaiting).
  Future<void> _ensurePlayer() {
    final existing = _setup;
    if (existing != null) return existing;
    late final Future<void> setup;
    setup = _doSetup().catchError((Object e) {
      // Let the next chunk try again, unless a flush already replaced it.
      if (identical(_setup, setup)) _setup = null;
      throw e;
    });
    return _setup = setup;
  }

  Future<void> _doSetup() async {
    // The plugin logs every call by default; keep audio out of the logs.
    await FlutterPcmSound.setLogLevel(LogLevel.none);
    await FlutterPcmSound.setup(sampleRate: 24000, channelCount: 1);
  }

  @override
  Future<void> play(Uint8List pcm24k) async {
    await _ensurePlayer();
    // feed() sends the whole backing buffer, so give it an exact copy.
    final copy = Uint8List.fromList(pcm24k);
    await FlutterPcmSound.feed(PcmArrayInt16(bytes: copy.buffer.asByteData()));
  }

  @override
  Future<void> flush() async {
    final setup = _setup;
    if (setup == null) return;
    // New chunks wait on the fresh setup started here.
    final next = Completer<void>();
    next.future.ignore(); // Unhandled if no chunk arrives before a failure.
    _setup = next.future;
    try {
      await setup.catchError((Object _) {});
      await FlutterPcmSound.release();
      await _doSetup();
      next.complete();
    } on Object catch (e) {
      _setup = null;
      next.completeError(e);
    }
  }

  @override
  Future<void> dispose() async {
    await stopMic();
    await _recorder.dispose();
    final setup = _setup;
    _setup = null;
    if (setup != null) {
      await setup.catchError((Object _) {});
      await FlutterPcmSound.release();
    }
  }
}
