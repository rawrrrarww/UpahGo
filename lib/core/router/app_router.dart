import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/admin/ui/admin_screen.dart';
import '../../features/applications/ui/applicants_screen.dart';
import '../../features/applications/ui/apply_screen.dart';
import '../../features/applications/ui/chat_screens.dart';
import '../../features/applications/ui/work_screen.dart';
import '../../features/auth/ui/otp_screen.dart';
import '../../features/auth/ui/phone_screen.dart';
import '../../features/auth/ui/session_loading_screen.dart';
import '../../features/auth/ui/welcome_screen.dart';
import '../../features/home/ui/home_screen.dart';
import '../../features/invitations/ui/invitations_screen.dart';
import '../../features/invitations/ui/suggested_workers_screen.dart';
import '../../features/jobs/ui/edit_job_screen.dart';
import '../../features/jobs/ui/job_detail_screen.dart';
import '../../features/jobs/ui/post_job_screen.dart';
import '../../features/profile/ui/my_data_screen.dart';
import '../../features/profile/ui/profile_screen.dart';
import '../../features/notifications/ui/notifications_screen.dart';
import '../../features/onboarding/ui/onboarding_screen.dart';
import '../../features/payment/ui/payment_screen.dart';
import '../../features/portfolio/ui/portfolio_screen.dart';
import '../../features/profile/ui/my_reviews_screen.dart';
import '../../features/verification/logic/verification_providers.dart';
import '../../features/verification/ui/ktp_capture_screen.dart';
import '../../features/verification/ui/ktp_review_screen.dart';
import '../../features/verification/ui/selfie_screen.dart';
import '../../features/verification/ui/verification_result_screen.dart';
import '../../features/wallet/ui/wallet_screen.dart';
import 'main_shell.dart';
import 'routes.dart';

export 'routes.dart' show AppRoutes;

final appRouterProvider = Provider<GoRouter>((ref) {
  // Re-run redirects whenever sign-in or verification status changes,
  // without rebuilding the router (which would lose the back stack).
  final refresh = ValueNotifier<SessionSnapshot>(
    ref.read(sessionSnapshotProvider),
  );
  ref.listen(sessionSnapshotProvider, (_, next) => refresh.value = next);

  final router = GoRouter(
    initialLocation: AppRoutes.loading,
    refreshListenable: refresh,
    redirect: (context, state) =>
        sessionRedirect(refresh.value, state.matchedLocation),
    routes: [
      GoRoute(
        path: AppRoutes.loading,
        builder: (context, state) => const SessionLoadingScreen(),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.phone,
        builder: (context, state) => const PhoneScreen(),
      ),
      GoRoute(
        path: AppRoutes.otp,
        // Without a phone number there is nothing to verify; go back.
        redirect: (context, state) =>
            state.extra is String ? null : AppRoutes.phone,
        builder: (context, state) => OtpScreen(phone: state.extra! as String),
      ),
      GoRoute(
        path: AppRoutes.verifyKtp,
        builder: (context, state) => const KtpCaptureScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyReview,
        builder: (context, state) => const KtpReviewScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifySelfie,
        builder: (context, state) => const SelfieScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyResult,
        builder: (context, state) => const VerificationResultScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.postJob,
        builder: (context, state) => const PostJobScreen(),
      ),
      GoRoute(
        path: '/jobs/:id',
        builder: (context, state) =>
            JobDetailScreen(jobId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/jobs/:id/apply',
        builder: (context, state) =>
            ApplyScreen(jobId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/jobs/:id/pay',
        builder: (context, state) =>
            PaymentScreen(jobId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.invitations,
        builder: (context, state) => const InvitationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.portfolio,
        builder: (context, state) => const PortfolioScreen(),
      ),
      GoRoute(
        path: AppRoutes.myReviews,
        builder: (context, state) => const MyReviewsScreen(),
      ),
      GoRoute(
        path: AppRoutes.admin,
        builder: (context, state) => const AdminScreen(),
      ),
      GoRoute(
        path: '/jobs/:id/edit',
        builder: (context, state) =>
            EditJobScreen(jobId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/jobs/:id/workers',
        builder: (context, state) => SuggestedWorkersScreen(
          jobId: state.pathParameters['id']!,
          held: state.uri.queryParameters['held'] == '1',
        ),
      ),
      GoRoute(
        path: '/jobs/:id/applicants',
        builder: (context, state) =>
            ApplicantsScreen(jobId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) =>
            ChatScreen(threadId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (context, state) => const OnboardingScreen(editing: true),
      ),
      GoRoute(
        path: AppRoutes.wallet,
        builder: (context, state) => const WalletScreen(),
      ),
      GoRoute(
        path: AppRoutes.myData,
        builder: (context, state) => const MyDataScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell),
        branches: [
          for (final (path, screen) in <(String, Widget)>[
            (AppRoutes.home, const HomeScreen()),
            (AppRoutes.work, const WorkScreen()),
            (AppRoutes.chats, const ChatListScreen()),
            (AppRoutes.profile, const ProfileScreen()),
          ])
            StatefulShellBranch(
              routes: [
                GoRoute(path: path, builder: (context, state) => screen),
              ],
            ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
