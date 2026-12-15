import '../../features/verification/logic/verification_status.dart';

abstract final class AppRoutes {
  static const loading = '/loading';
  static const welcome = '/welcome';
  static const phone = '/login/phone';
  static const otp = '/login/otp';
  static const verifyKtp = '/verify/ktp';
  static const verifyReview = '/verify/review';
  static const verifySelfie = '/verify/selfie';
  static const verifyResult = '/verify/result';
  static const onboarding = '/onboarding';
  static const home = '/';
  static const postJob = '/post';
  static const work = '/work';
  static const chats = '/chats';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const wallet = '/profile/wallet';
  static const myData = '/profile/data';
  static String job(String id) => '/jobs/$id';
  static String apply(String id) => '/jobs/$id/apply';
  static String applicants(String id) => '/jobs/$id/applicants';
  static String editJob(String id) => '/jobs/$id/edit';
  static String pay(String id) => '/jobs/$id/pay';

  /// Matching workers right after "Posting dan cari pekerja".
  static String suggestWorkers(String id, {bool held = false}) =>
      '/jobs/$id/workers${held ? '?held=1' : ''}';
  static const notifications = '/notifications';
  static const admin = '/admin';
  static const invitations = '/invitations';
  static const portfolio = '/profile/portfolio';
  static const myReviews = '/profile/reviews';
  static String chat(String threadId) => '/chat/$threadId';
}

/// What the router needs to know about the current user.
class SessionSnapshot {
  const SessionSnapshot.signedOut()
    : signedIn = false,
      status = null,
      statusLoading = false,
      onboarded = true;

  const SessionSnapshot.loadingStatus()
    : signedIn = true,
      status = null,
      statusLoading = true,
      onboarded = true;

  const SessionSnapshot.signedIn(
    VerificationStatus this.status, {
    this.onboarded = true,
  }) : signedIn = true,
       statusLoading = false;

  final bool signedIn;
  final bool statusLoading;
  final VerificationStatus? status;

  /// Finished the F-AI-01 profile (name, domicile, one skill).
  final bool onboarded;
}

/// Where a user may be (BR-01). Returns the path to redirect to, or null to
/// stay.
///
/// * Signed out: only welcome and login screens.
/// * Not yet verified: only the KTP flow.
/// * Rejected (under 18): only the result screen, which offers sign-out.
/// * Pending review or verified without a profile: only onboarding.
/// * Pending review or verified: the app. Pending users may browse jobs but
///   every transaction is blocked server-side until verified.
String? sessionRedirect(SessionSnapshot session, String location) {
  bool at(String prefix) => location.startsWith(prefix);
  final inLogin = at(AppRoutes.welcome) || at('/login/');
  final inVerify = at('/verify/');

  if (!session.signedIn) return inLogin ? null : AppRoutes.welcome;
  if (session.statusLoading) {
    return location == AppRoutes.loading ? null : AppRoutes.loading;
  }

  switch (session.status!) {
    case VerificationStatus.unverified:
      return inVerify && location != AppRoutes.verifyResult
          ? null
          : AppRoutes.verifyKtp;
    case VerificationStatus.rejected:
      return location == AppRoutes.verifyResult ? null : AppRoutes.verifyResult;
    case VerificationStatus.pendingReview:
    case VerificationStatus.verified:
      if (location == AppRoutes.verifyResult) return null;
      if (!session.onboarded) {
        return location == AppRoutes.onboarding ? null : AppRoutes.onboarding;
      }
      return inLogin ||
              inVerify ||
              location == AppRoutes.loading ||
              location == AppRoutes.onboarding
          ? AppRoutes.home
          : null;
  }
}
