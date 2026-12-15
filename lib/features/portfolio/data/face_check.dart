import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

/// Looks for faces in portfolio photos on the phone (PRD F-AI-02). The photo
/// never leaves the device for this check.
abstract class FaceCheck {
  /// True when the photo shows at least one face. Throws when the detector
  /// cannot read the file; the caller then falls back to the written warning.
  Future<bool> hasFace(String path);
}

class MlKitFaceCheck implements FaceCheck {
  @override
  Future<bool> hasFace(String path) async {
    final detector = FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.fast,
        minFaceSize: 0.1,
      ),
    );
    try {
      final faces = await detector.processImage(InputImage.fromFilePath(path));
      return faces.isNotEmpty;
    } finally {
      await detector.close();
    }
  }
}

final faceCheckProvider = Provider<FaceCheck>((ref) => MlKitFaceCheck());

/// Photos among [paths] that show a face, in the same order. Stops at the
/// first unreadable photo so the caller can show the general warning.
Future<List<String>> photosWithFaces(
  FaceCheck check,
  Iterable<String> paths,
) async {
  final found = <String>[];
  for (final path in paths) {
    if (await check.hasFace(path)) found.add(path);
  }
  return found;
}
