import '../../../l10n/app_localizations.dart';
import '../data/auth_repository.dart';

extension AuthFailureMessage on AuthFailure {
  String message(AppLocalizations l10n) => switch (this) {
    AuthFailure.cancelled => l10n.authErrorCancelled,
    AuthFailure.invalidCode => l10n.authErrorInvalidCode,
    AuthFailure.tooManyAttempts => l10n.authErrorTooManyAttempts,
    AuthFailure.network => l10n.authErrorNetwork,
    AuthFailure.unknown => l10n.authErrorUnknown,
  };
}

AuthFailure authFailureOf(Object error) =>
    error is AuthFailureException ? error.failure : AuthFailure.unknown;
