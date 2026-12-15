import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/logic/auth_providers.dart';
import '../../auth/ui/otp_screen.dart';
import '../../auth/ui/phone_screen.dart';
import '../logic/admin_providers.dart';
import 'admin_screen.dart';

/// Internal moderation panel in the browser (PRD 5.1, Bab 11: "Panel admin
/// sederhana (web internal)"). Same screens and RPCs as the in-app panel;
/// sign-in is the phone OTP flow. Build with
/// `flutter build web -t lib/main_admin.dart --dart-define-from-file=.env`.
class AdminWebApp extends ConsumerWidget {
  const AdminWebApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).adminTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      locale: UpahGoApp.locale,
      supportedLocales: const [UpahGoApp.locale],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      // Phone-sized screens, kept readable on a wide monitor.
      builder: (context, child) => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: child,
          ),
        ),
      ),
      routerConfig: ref.watch(_adminRouterProvider),
    );
  }
}

final _adminRouterProvider = Provider<GoRouter>((ref) {
  final signedIn = ValueNotifier<bool>(
    ref.read(currentUserProvider).value != null,
  );
  ref.listen(
    currentUserProvider,
    (_, next) => signedIn.value = next.value != null,
  );

  final router = GoRouter(
    initialLocation: AppRoutes.admin,
    refreshListenable: signedIn,
    redirect: (context, state) {
      final inLogin = state.matchedLocation.startsWith('/login/');
      if (!signedIn.value) return inLogin ? null : AppRoutes.phone;
      return inLogin ? AppRoutes.admin : null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.phone,
        builder: (context, state) => const PhoneScreen(),
      ),
      GoRoute(
        path: AppRoutes.otp,
        redirect: (context, state) =>
            state.extra is String ? null : AppRoutes.phone,
        builder: (context, state) => OtpScreen(phone: state.extra! as String),
      ),
      GoRoute(
        path: AppRoutes.admin,
        builder: (context, state) => const _AdminGate(),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    signedIn.dispose();
  });
  return router;
});

/// Only staff get the panel; the server checks is_admin again on every RPC.
class _AdminGate extends ConsumerWidget {
  const _AdminGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: AsyncBody<bool>(
        value: ref.watch(isAdminProvider),
        onRetry: () => ref.invalidate(isAdminProvider),
        builder: (isAdmin) => isAdmin
            ? const AdminScreen()
            : Padding(
                padding: const EdgeInsets.all(AppSpacing.gutter),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InlineMessage.error(text: l10n.adminNotAdmin),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton(
                      onPressed: () =>
                          ref.read(authRepositoryProvider).signOut(),
                      child: Text(l10n.commonSignOut),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
