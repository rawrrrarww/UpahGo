import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../onboarding/logic/onboarding_controller.dart';
import '../../verification/logic/verification_providers.dart';
import '../logic/auth_providers.dart';
import '../../../core/widgets/brand_loader.dart';

/// Shown while the signed-in user's status loads; offers retry and sign-out
/// when it cannot load (e.g. no signal).
class SessionLoadingScreen extends ConsumerWidget {
  const SessionLoadingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final failed =
        ref.watch(myVerificationStatusProvider).hasError ||
        ref.watch(onboardedProvider).hasError;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.gutter),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!failed)
                  const BrandLoader.inline(intro: true)
                else ...[
                  const BrandLogo(
                    variant: BrandLogoVariant.mark,
                    height: AppSizes.heroBadge,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  InlineMessage.error(text: l10n.loadingStatusError),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: () {
                      ref.read(myVerificationStatusProvider.notifier).retry();
                      ref.read(onboardedProvider.notifier).retry();
                    },
                    child: Text(l10n.commonRetry),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: () => ref.read(authRepositoryProvider).signOut(),
                    child: Text(l10n.commonSignOut),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
