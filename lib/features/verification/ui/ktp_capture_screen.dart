import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/logic/auth_providers.dart';
import '../../profile/logic/profile_providers.dart';
import '../logic/ktp_parser.dart';
import '../logic/verification_providers.dart';
import 'verification_messages.dart';

/// Step 1/3: take a photo of the KTP; OCR runs on the phone (ML Kit).
class KtpCaptureScreen extends ConsumerStatefulWidget {
  const KtpCaptureScreen({super.key});

  @override
  ConsumerState<KtpCaptureScreen> createState() => _KtpCaptureScreenState();
}

class _KtpCaptureScreenState extends ConsumerState<KtpCaptureScreen> {
  bool _busy = false;
  bool _cameraError = false;
  bool _consent = false;
  bool _consentFailed = false;

  Future<void> _takePhoto() async {
    setState(() {
      _busy = true;
      _cameraError = false;
      _consentFailed = false;
    });
    // UU PDP: explicit consent is stored before any KTP data is taken.
    try {
      await ref.read(profileRepositoryProvider).recordDataConsent();
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _consentFailed = true;
        });
      }
      return;
    }
    try {
      final path = await ref.read(photoTakerProvider).takeKtpPhoto();
      if (path == null) return; // User backed out of the camera.

      KtpFields fields;
      try {
        fields = await ref.read(verificationRepositoryProvider).readKtp(path);
      } catch (_) {
        // OCR failed: fall back to typing the fields by hand.
        fields = const KtpFields();
      }
      ref.read(verificationDraftProvider.notifier).setKtp(path, fields);
      if (mounted) context.push(AppRoutes.verifyReview);
    } catch (_) {
      if (mounted) setState(() => _cameraError = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    // Not verified yet, so there is no app to go back to: Back signs out
    // and returns to the login start.
    void leave() => ref.read(authRepositoryProvider).signOut();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) leave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.commonBack,
            icon: const Icon(Icons.arrow_back),
            onPressed: leave,
          ),
          title: StepProgressBar(
            step: 1,
            total: verificationSteps,
            semanticLabel: l10n.verifyStepLabel(1, verificationSteps),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.gutter),
            children: [
              const SizedBox(height: AppSpacing.md),
              const Center(child: HeroIconBadge(icon: Icons.badge_outlined)),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.ktpTitle, style: textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.xs),
              Text(l10n.ktpWhy, style: textTheme.bodyLarge),
              const SizedBox(height: AppSpacing.lg),
              TipRow(icon: Icons.wb_sunny_outlined, text: l10n.ktpTipLight),
              TipRow(icon: Icons.crop_free, text: l10n.ktpTipFlat),
              TipRow(icon: Icons.text_fields, text: l10n.ktpTipReadable),
              const SizedBox(height: AppSpacing.md),
              InlineMessage.info(text: l10n.consentDetail),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _consent,
                onChanged: (v) => setState(() => _consent = v ?? false),
                title: Text(l10n.consentAgree),
              ),
              if (_consentFailed) ...[
                const SizedBox(height: AppSpacing.md),
                InlineMessage.error(text: l10n.postFailed),
              ],
              if (_cameraError) ...[
                const SizedBox(height: AppSpacing.md),
                InlineMessage.error(text: l10n.ktpCameraError),
              ],
            ],
          ),
        ),
        bottomNavigationBar: BottomActionArea(
          children: [
            BusyFilledButton(
              label: l10n.ktpTakePhoto,
              busyLabel: l10n.ktpReading,
              icon: Icons.photo_camera_outlined,
              busy: _busy,
              onPressed: _consent ? _takePhoto : null,
            ),
          ],
        ),
      ),
    );
  }
}
