/// Mirrors `profiles.verification_status` (docs/glossary.md).
enum VerificationStatus {
  unverified,
  pendingReview,
  verified,
  rejected;

  static VerificationStatus fromDb(String? value) => switch (value) {
    'pending_review' => pendingReview,
    'verified' => verified,
    'rejected' => rejected,
    _ => unverified,
  };
}
