import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../logic/liveness.dart';

/// Reads faces in a photo on the phone (PRD 7.1, liveness). The photo never
/// leaves the device for this check.
abstract class FaceReader {
  /// Throws when the detector cannot read the file.
  Future<FaceReading> read(String path);
}

class MlKitFaceReader implements FaceReader {
  @override
  Future<FaceReading> read(String path) async {
    final detector = FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.accurate,
        enableClassification: true,
        // The KTP portrait is small in the card photo.
        minFaceSize: 0.05,
      ),
    );
    try {
      final faces = await detector.processImage(InputImage.fromFilePath(path));
      final face = faces.length == 1 ? faces.single : null;
      return FaceReading(
        faces: faces.length,
        smile: face?.smilingProbability,
        leftEyeOpen: face?.leftEyeOpenProbability,
        rightEyeOpen: face?.rightEyeOpenProbability,
      );
    } finally {
      await detector.close();
    }
  }
}

final faceReaderProvider = Provider<FaceReader>((ref) => MlKitFaceReader());
