import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

import '../../../core/utils/uuid.dart';

/// Records a chat voice message on the phone (PRD Bab 10: voice for every
/// core feature). AAC at a low bit rate keeps two minutes well under the
/// 5 MB bucket limit.
abstract class VoiceRecorder {
  /// False when the microphone permission is refused.
  Future<bool> start();

  /// The recorded file, or null when nothing was recorded.
  Future<String?> stop();

  /// Stops and throws the recording away.
  Future<void> cancel();

  /// Releases the microphone; the recorder cannot be used afterwards.
  Future<void> dispose();
}

class RecordVoiceRecorder implements VoiceRecorder {
  final _recorder = AudioRecorder();

  @override
  Future<bool> start() async {
    if (!await _recorder.hasPermission()) return false;
    final path = '${Directory.systemTemp.path}/voice-${uuidV4()}.m4a';
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 32000,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: path,
    );
    return true;
  }

  @override
  Future<String?> stop() => _recorder.stop();

  @override
  Future<void> cancel() => _recorder.cancel();

  @override
  Future<void> dispose() => _recorder.dispose();
}

/// Makes a recorder; the chat screen creates one on first use and disposes
/// it when it closes.
final voiceRecorderFactoryProvider = Provider<VoiceRecorder Function()>(
  (ref) => RecordVoiceRecorder.new,
);
