import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../data/auth_repository.dart';
import '../logic/auth_providers.dart';
import 'auth_messages.dart';
import 'welcome_backdrop.dart';

/// First screen for signed-out users: full-screen work
/// photos that change every 2.5 seconds, white logo and copy over a
/// deep-orange scrim, and two ways in: phone OTP or Google (PRD 7.1).
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  bool _googleBusy = false;
  AuthFailure? _error;

  Future<void> _signInWithGoogle() async {
    setState(() {
      _googleBusy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
      // The router moves on when the session changes.
    } catch (e) {
      final failure = authFailureOf(e);
      if (mounted) {
        setState(
          () => _error = failure == AuthFailure.cancelled ? null : failure,
        );
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final onPhoto = textTheme.headlineSmall?.copyWith(color: AppColors.white);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.orangeText,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const WelcomeBackdrop(),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.gutter,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // The logo sits in the middle of the free space above
                    // the tagline and buttons.
                    const Expanded(
                      child: Center(
                        child: BrandLogo(
                          variant: BrandLogoVariant.white,
                          height: AppSizes.welcomeLogo,
                        ),
                      ),
                    ),
                    Text(l10n.welcomeTagline, style: onPhoto),
                    const SizedBox(height: AppSpacing.xl),
                    if (_error != null) ...[
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: InlineMessage.error(
                            text: _error!.message(l10n),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.white,
                        foregroundColor: AppColors.burntOrange,
                      ),
                      onPressed: _googleBusy
                          ? null
                          : () => context.push(AppRoutes.phone),
                      icon: const Icon(Icons.phone_android),
                      label: Text(l10n.welcomePhoneButton),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        // The theme's white fill would hide the white label.
                        backgroundColor: Colors.transparent,
                        foregroundColor: AppColors.white,
                        side: const BorderSide(
                          color: AppColors.white,
                          width: 2,
                        ),
                      ),
                      onPressed: _googleBusy ? null : _signInWithGoogle,
                      icon: _googleBusy
                          ? const SizedBox.square(
                              dimension: AppSizes.rowIcon,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: AppColors.white,
                              ),
                            )
                          : const _GoogleMark(),
                      label: Text(l10n.welcomeGoogleButton),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.welcomeAgeNote,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Google's "G" (developers.google.com/identity branding) on a white disc so
/// its colours stay true on the orange photo scrim.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSizes.rowIcon + AppSpacing.xs,
      height: AppSizes.rowIcon + AppSpacing.xs,
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: const BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
      ),
      child: Image.asset(
        'assets/brand/google_g.png',
        excludeFromSemantics: true,
      ),
    );
  }
}
