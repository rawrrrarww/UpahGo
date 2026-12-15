import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:speech_to_text/speech_to_text.dart';

final speechInputProvider = Provider<SpeechInput>((ref) => DeviceSpeechInput());
final locationReaderProvider = Provider<LocationReader>(
  (ref) => DeviceLocationReader(),
);

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);
  final double latitude;
  final double longitude;
}

/// Android's on-device speech recognition in Indonesian.
abstract class SpeechInput {
  /// Starts listening. Returns false when speech is unavailable or the
  /// microphone is not allowed. [onWords] gets the running transcript,
  /// [onLevel] the microphone loudness normalized to 0..1 (for a visualizer),
  /// and [onDone] fires once listening stops.
  Future<bool> start({
    required void Function(String words) onWords,
    required void Function() onDone,
    void Function(double level)? onLevel,
  });
  Future<void> stop();
}

class DeviceSpeechInput implements SpeechInput {
  final _speech = SpeechToText();
  void Function()? _onDone;
  // Cached so the second tap does not re-run engine discovery.
  String? _localeId;
  bool _localeResolved = false;

  void _finish() {
    final done = _onDone;
    _onDone = null;
    done?.call();
  }

  /// Indonesian when the installed engine has it, otherwise the device
  /// default. A hard-coded 'id_ID' fails silently on engines that ship only
  /// a few locales, which looked like "the mic does nothing".
  ///
  /// The engine query is capped: on some ROMs `locales()` never answers, and
  /// awaiting it forever left the button stuck in "listening" with no text.
  Future<String?> _resolveLocale() async {
    if (_localeResolved) return _localeId;
    _localeResolved = true;
    try {
      final locales = await _speech.locales().timeout(
        const Duration(seconds: 3),
        onTimeout: () => const <LocaleName>[],
      );
      final ids = locales.map((l) => l.localeId).toList();
      _localeId = ids.firstWhere(
        (id) => id.toLowerCase().replaceAll('-', '_').startsWith('id'),
        orElse: () => '',
      );
      if (_localeId!.isEmpty) _localeId = null;
    } on Object {
      _localeId = null;
    }
    return _localeId;
  }

  @override
  Future<bool> start({
    required void Function(String words) onWords,
    required void Function() onDone,
    void Function(double level)? onLevel,
  }) async {
    // Register the done-callback first: if initialize() or listen() hangs, the
    // stop tap must still be able to clear the listening state.
    _onDone = onDone;
    try {
      final available = await _speech
          .initialize(
            onStatus: (status) {
              _log('status=$status');
              if (status == SpeechToText.doneStatus ||
                  status == SpeechToText.notListeningStatus) {
                _finish();
              }
            },
            onError: (e) {
              _log('error=${e.errorMsg} permanent=${e.permanent}');
              _finish();
            },
          )
          .timeout(const Duration(seconds: 8), onTimeout: () => false);
      _log('available=$available');
      if (!available) {
        _finish();
        return false;
      }
      final localeId = await _resolveLocale();
      _log('locale=$localeId');
      await _speech.listen(
        onResult: (result) {
          _log('words="${result.recognizedWords}" final=${result.finalResult}');
          onWords(result.recognizedWords);
        },
        // Android reports dB roughly -2..10; scale to 0..1 for the bars.
        onSoundLevelChange: (level) {
          _log('level=$level');
          onLevel?.call((level / 10).clamp(0.0, 1.0));
        },
        listenOptions: SpeechListenOptions(
          localeId: localeId,
          partialResults: true,
          // Dictation suits answering onboarding questions; a long listen
          // window + pause tolerance stops it cutting the user off.
          listenMode: ListenMode.dictation,
          listenFor: const Duration(minutes: 2),
          pauseFor: const Duration(seconds: 4),
        ),
      );
      _log('listen started');
      return true;
    } on Object catch (e) {
      _log('thrown=$e');
      _finish();
      return false;
    }
  }

  /// Debug-only trace of the speech engine; silent in release builds.
  void _log(String message) {
    if (kDebugMode) debugPrint('STT $message');
  }

  @override
  Future<void> stop() async {
    try {
      await _speech.stop();
    } on Object {
      // Stopping a session that already ended is not an error.
    }
    _finish();
  }
}

/// The phone's position, or null when GPS is off or permission is refused.
abstract class LocationReader {
  Future<GeoPoint?> current();
}

class DeviceLocationReader implements LocationReader {
  @override
  Future<GeoPoint?> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return GeoPoint(position.latitude, position.longitude);
    } on Object {
      return null;
    }
  }
}
