import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/logic/auth_providers.dart';
import '../logic/verification_providers.dart';
import '../logic/verification_status.dart';

/// Outcome of the KTP check. Under-18 users stay here (BR-01) and can only
/// sign out.
class VerificationResultScreen extends ConsumerWidget {
  const VerificationResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final status = switch (ref.watch(myVerificationStatusProvider)) {
      AsyncData(value: final VerificationStatus s) => s,
      _ => VerificationStatus.pendingReview,
    };

    final (icon, background, foreground, title, body) = switch (status) {
      VerificationStatus.verified => (
        Icons.verified_outlined,
        AppColors.successContainer,
        AppColors.onSuccessContainer,
        l10n.resultVerifiedTitle,
        l10n.resultVerifiedBody,
      ),
      VerificationStatus.rejected => (
        Icons.block_outlined,
        AppColors.dangerContainer,
        AppColors.onDangerContainer,
        l10n.resultRejectedTitle,
        l10n.resultRejectedBody,
      ),
      _ => (
        Icons.hourglass_top_outlined,
        AppColors.warningContainer,
        AppColors.onWarningContainer,
        l10n.resultPendingTitle,
        l10n.resultPendingBody,
      ),
    };
    final rejected = status == VerificationStatus.rejected;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: HeroIconBadge(
                  icon: icon,
                  background: background,
                  foreground: foreground,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                body,
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge,
              ),
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomActionArea(
        children: [
          if (rejected)
            OutlinedButton.icon(
              onPressed: () => ref.read(authRepositoryProvider).signOut(),
              icon: const Icon(Icons.logout),
              label: Text(l10n.commonSignOut),
            )
          else
            FilledButton(
              onPressed: () => context.go(AppRoutes.home),
              child: Text(l10n.commonContinue),
            ),
        ],
      ),
    );
  }
}
