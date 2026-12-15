import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/routes.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/logic/auth_providers.dart';
import '../../onboarding/logic/onboarding_controller.dart';
import '../data/verification_repository.dart';
import 'ktp_parser.dart';
import 'verification_status.dart';

final verificationRepositoryProvider = Provider<VerificationRepository>(
  (ref) => SupabaseVerificationRepository(ref.watch(supabaseClientProvider)),
);

final photoTakerProvider = Provider<PhotoTaker>(
  (ref) => ImagePickerPhotoTaker(),
);

/// The signed-in user's verification status; null when signed out.
class MyVerificationStatusNotifier extends AsyncNotifier<VerificationStatus?> {
  @override
  Future<VerificationStatus?> build() async {
    final user = await ref.watch(currentUserProvider.future);
    if (user == null) return null;
    return ref.watch(verificationRepositoryProvider).fetchMyStatus();
  }

  /// Set straight from the verify-identity answer, so the router never
  /// passes through a loading state (which would skip the result screen).
  void setStatus(VerificationStatus status) => state = AsyncData(status);

  /// Re-reads the status (e.g. after an admin decided) without a loading
  /// state, so the screen the user is on stays put.
  Future<void> refreshQuietly() async {
    if (state.value == null) return;
    try {
      final now = await ref
          .read(verificationRepositoryProvider)
          .fetchMyStatus();
      if (now != state.value) state = AsyncData(now);
    } on Object {
      // Offline: keep what we have.
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }
}

final myVerificationStatusProvider =
    AsyncNotifierProvider<MyVerificationStatusNotifier, VerificationStatus?>(
      MyVerificationStatusNotifier.new,
    );

/// What the router needs: signed in? which verification status?
final sessionSnapshotProvider = Provider<SessionSnapshot>((ref) {
  final user = ref.watch(currentUserProvider);
  final status = ref.watch(myVerificationStatusProvider);
  final onboarded = ref.watch(onboardedProvider);

  return switch (user) {
    AsyncData(value: null) => const SessionSnapshot.signedOut(),
    AsyncData() => switch (status) {
      AsyncData(value: final VerificationStatus s) => switch (onboarded) {
        AsyncData(value: final bool done) => SessionSnapshot.signedIn(
          s,
          onboarded: done,
        ),
        _ => const SessionSnapshot.loadingStatus(),
      },
      _ => const SessionSnapshot.loadingStatus(),
    },
    _ => const SessionSnapshot.loadingStatus(),
  };
});

// ---------------------------------------------------------------------------
// The KTP flow draft, kept across the three steps.
// ---------------------------------------------------------------------------

class VerificationDraft {
  const VerificationDraft({
    this.ktpImagePath,
    this.ocr = const KtpFields(),
    this.nik = '',
    this.fullName = '',
    this.birthDate,
  });

  final String? ktpImagePath;

  /// What OCR read, kept to detect user edits.
  final KtpFields ocr;

  /// What the user confirmed on the review screen.
  final String nik;
  final String fullName;
  final DateTime? birthDate;

  bool get editedByUser =>
      nik != (ocr.nik ?? '') ||
      fullName != (ocr.fullName ?? '') ||
      birthDate != ocr.birthDate;
}

class VerificationDraftNotifier extends Notifier<VerificationDraft> {
  @override
  VerificationDraft build() => const VerificationDraft();

  void setKtp(String imagePath, KtpFields ocr) {
    state = VerificationDraft(
      ktpImagePath: imagePath,
      ocr: ocr,
      nik: ocr.nik ?? '',
      fullName: ocr.fullName ?? '',
      birthDate: ocr.birthDate,
    );
  }

  void confirmFields({
    required String nik,
    required String fullName,
    required DateTime birthDate,
  }) {
    state = VerificationDraft(
      ktpImagePath: state.ktpImagePath,
      ocr: state.ocr,
      nik: nik,
      fullName: fullName,
      birthDate: birthDate,
    );
  }

  void reset() => state = const VerificationDraft();
}

final verificationDraftProvider =
    NotifierProvider<VerificationDraftNotifier, VerificationDraft>(
      VerificationDraftNotifier.new,
    );

/// Field checks for the review form. Returns null when valid.
enum KtpFieldError {
  nikFormat,
  nameTooShort,
  birthDateMissing,
  birthDateFuture,
}

KtpFieldError? validateNik(String nik) =>
    RegExp(r'^\d{16}$').hasMatch(nik) ? null : KtpFieldError.nikFormat;

KtpFieldError? validateFullName(String name) =>
    name.trim().replaceAll(RegExp(r'[^A-Za-z]'), '').length >= 2
    ? null
    : KtpFieldError.nameTooShort;

KtpFieldError? validateBirthDate(DateTime? date, DateTime today) {
  if (date == null) return KtpFieldError.birthDateMissing;
  if (date.isAfter(today)) return KtpFieldError.birthDateFuture;
  return null;
}
