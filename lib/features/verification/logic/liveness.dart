/// Liveness from two still selfies (PRD 7.1): a plain look with open eyes,
/// then a smile. A printed photo or a screen cannot change expression on
/// request. Matching the face to the KTP portrait stays simulated in the
/// prototype (needs a licensed e-KYC service).
library;

/// What the detector saw in one photo. Probabilities are 0..1, or null when
/// the face was not frontal enough to tell.
class FaceReading {
  const FaceReading({
    required this.faces,
    this.smile,
    this.leftEyeOpen,
    this.rightEyeOpen,
  });

  final int faces;
  final double? smile;
  final double? leftEyeOpen;
  final double? rightEyeOpen;
}

enum LivenessProblem { noFace, manyFaces, eyesClosed, noSmile, ktpNoFace }

const _eyesOpenMin = 0.4;
const _smileMin = 0.7;

/// Smile must rise by this much from the first photo, so a photo of someone
/// already smiling does not pass both steps.
const _smileRiseMin = 0.3;

LivenessProblem? _oneFace(FaceReading r) => switch (r.faces) {
  0 => LivenessProblem.noFace,
  1 => null,
  _ => LivenessProblem.manyFaces,
};

/// Step 1: exactly one face, eyes open.
LivenessProblem? checkLookPhoto(FaceReading r) {
  final faces = _oneFace(r);
  if (faces != null) return faces;
  final closed = [
    r.leftEyeOpen,
    r.rightEyeOpen,
  ].any((p) => p != null && p < _eyesOpenMin);
  return closed ? LivenessProblem.eyesClosed : null;
}

/// Step 2: exactly one face, now clearly smiling.
LivenessProblem? checkSmilePhoto(FaceReading look, FaceReading smile) {
  final faces = _oneFace(smile);
  if (faces != null) return faces;
  final now = smile.smile;
  if (now == null || now < _smileMin) return LivenessProblem.noSmile;
  if (now - (look.smile ?? 0) < _smileRiseMin) return LivenessProblem.noSmile;
  return null;
}

/// The KTP photo must show its portrait.
LivenessProblem? checkKtpPhoto(FaceReading r) =>
    r.faces == 0 ? LivenessProblem.ktpNoFace : null;
