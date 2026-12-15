import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../data/face_reader.dart';
import '../data/verification_repository.dart';
import '../logic/liveness.dart';
import '../logic/verification_providers.dart';
import 'verification_messages.dart';

/// Step 3/3: two selfies for liveness (look, then smile), then send
/// everything to verify-identity (PRD 7.1).
class SelfieScreen extends ConsumerStatefulWidget {
  const SelfieScreen({super.key});

  @override
  ConsumerState<SelfieScreen> createState() => _SelfieScreenState();
}

class _SelfieScreenState extends ConsumerState<SelfieScreen> {
  bool _busy = false;
  VerificationFailure? _error;
  bool _cameraError = false;
  LivenessProblem? _problem;
  bool _checkFailed = false;

  /// The first selfie (plain look). It is the one sent, like an ID photo.
  String? _lookPath;
  FaceReading? _look;

  void _restart() => setState(() {
    _lookPath = null;
    _look = null;
    _problem = null;
    _checkFailed = false;
  });

  /// Null when the detector cannot read the photo; the screen says so.
  Future<FaceReading?> _read(String path) async {
    try {
      return await ref.read(faceReaderProvider).read(path);
    } catch (_) {
      if (mounted) setState(() => _checkFailed = true);
      return null;
    }
  }

  Future<void> _next() async {
    final draft = ref.read(verificationDraftProvider);
    // The draft lives in memory; if Android killed the app while the camera
    // was open, start the KTP step again instead of crashing.
    if (draft.ktpImagePath == null || draft.birthDate == null) {
      context.go(AppRoutes.verifyKtp);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _cameraError = false;
      _problem = null;
      _checkFailed = false;
    });
    try {
      final look = _look;
      if (look == null) {
        final ktp = await _read(draft.ktpImagePath!);
        if (ktp == null) return;
        final ktpProblem = checkKtpPhoto(ktp);
        if (ktpProblem != null) {
          if (mounted) setState(() => _problem = ktpProblem);
          return;
        }
      }

      final String? path;
      try {
        path = await ref.read(photoTakerProvider).takeSelfie();
      } catch (_) {
        if (mounted) setState(() => _cameraError = true);
        return;
      }
      if (path == null) return; // Backed out of the camera.

      final reading = await _read(path);
      if (reading == null) return;
      if (look == null) {
        final problem = checkLookPhoto(reading);
        if (mounted) {
          setState(() {
            _problem = problem;
            if (problem == null) {
              _look = reading;
              _lookPath = path;
            }
          });
        }
        return;
      }

      final problem = checkSmilePhoto(look, reading);
      if (problem != null) {
        if (mounted) setState(() => _problem = problem);
        return;
      }

      final status = await ref
          .read(verificationRepositoryProvider)
          .submit(
            VerificationSubmission(
              ktpImagePath: draft.ktpImagePath!,
              selfieImagePath: _lookPath!,
              nik: draft.nik,
              fullName: draft.fullName,
              birthDate: draft.birthDate!,
              editedByUser: draft.editedByUser,
            ),
          );
      ref.read(verificationDraftProvider.notifier).reset();
      ref.read(myVerificationStatusProvider.notifier).setStatus(status);
      if (mounted) context.go(AppRoutes.verifyResult);
    } on VerificationFailureException catch (e) {
      if (mounted) setState(() => _error = e.failure);
    } catch (_) {
      if (mounted) setState(() => _error = VerificationFailure.unknown);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _problemText(AppLocalizations l10n, LivenessProblem p) => switch (p) {
    LivenessProblem.noFace => l10n.selfieNoFace,
    LivenessProblem.manyFaces => l10n.selfieManyFaces,
    LivenessProblem.eyesClosed => l10n.selfieEyesClosed,
    LivenessProblem.noSmile => l10n.selfieNoSmile,
    LivenessProblem.ktpNoFace => l10n.ktpNoFace,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final smileStep = _look != null;

    return Scaffold(
      appBar: AppBar(
        title: StepProgressBar(
          step: 3,
          total: verificationSteps,
          semanticLabel: l10n.verifyStepLabel(3, verificationSteps),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
        children: [
          const SizedBox(height: AppSpacing.md),
          Center(
            child: HeroIconBadge(
              icon: smileStep
                  ? Icons.sentiment_very_satisfied_outlined
                  : Icons.face_outlined,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.selfieTitle, style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.sm),
          Text(
            smileStep ? l10n.selfieStepSmile : l10n.selfieStepLook,
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          TipRow(icon: Icons.light_mode_outlined, text: l10n.selfieTipFace),
          TipRow(icon: Icons.masks_outlined, text: l10n.selfieTipNoMask),
          const SizedBox(height: AppSpacing.md),
          InlineMessage.info(text: l10n.selfieSimulationNote),
          if (_problem != null) ...[
            const SizedBox(height: AppSpacing.md),
            InlineMessage.error(text: _problemText(l10n, _problem!)),
            if (_problem == LivenessProblem.ktpNoFace)
              TextButton.icon(
                onPressed: () => context.go(AppRoutes.verifyKtp),
                icon: const Icon(Icons.badge_outlined),
                label: Text(l10n.ktpRetake),
              ),
          ],
          if (_checkFailed) ...[
            const SizedBox(height: AppSpacing.md),
            InlineMessage.error(text: l10n.selfieCheckFailed),
          ],
          if (_cameraError) ...[
            const SizedBox(height: AppSpacing.md),
            InlineMessage.error(text: l10n.ktpCameraError),
          ],
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            InlineMessage.error(text: _error!.message(l10n)),
          ],
        ],
      ),
      bottomNavigationBar: BottomActionArea(
        children: [
          BusyFilledButton(
            label: smileStep ? l10n.selfieTakeSmile : l10n.selfieTakeLook,
            busyLabel: smileStep ? l10n.selfieSending : l10n.commonLoading,
            icon: Icons.photo_camera_front_outlined,
            busy: _busy,
            onPressed: _next,
          ),
          if (smileStep && !_busy)
            TextButton(onPressed: _restart, child: Text(l10n.selfieRestart)),
        ],
      ),
    );
  }
}
