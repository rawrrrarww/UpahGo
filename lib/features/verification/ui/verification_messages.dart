import '../../../l10n/app_localizations.dart';
import '../data/verification_repository.dart';
import '../logic/verification_providers.dart';

/// The KTP flow has three steps: KTP photo, check fields, selfie.
const verificationSteps = 3;

extension VerificationFailureMessage on VerificationFailure {
  String message(AppLocalizations l10n) => switch (this) {
    VerificationFailure.nikAlreadyRegistered => l10n.verifyErrorNikTaken,
    VerificationFailure.invalidData => l10n.verifyErrorInvalid,
    VerificationFailure.network => l10n.verifyErrorNetwork,
    VerificationFailure.unknown => l10n.verifyErrorUnknown,
  };
}

extension KtpFieldErrorMessage on KtpFieldError {
  String message(AppLocalizations l10n) => switch (this) {
    KtpFieldError.nikFormat => l10n.reviewNikError,
    KtpFieldError.nameTooShort => l10n.reviewNameError,
    KtpFieldError.birthDateMissing => l10n.reviewBirthDateError,
    KtpFieldError.birthDateFuture => l10n.reviewBirthDateFuture,
  };
}
