import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../data/auth_repository.dart';
import '../logic/auth_providers.dart';
import '../logic/phone_number.dart';
import 'auth_messages.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.phone});

  /// E.164, e.g. "+6281234567890".
  final String phone;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  /// Supabase allows a new code about once a minute per number.
  static const _resendCooldown = 60;

  final _controller = TextEditingController();
  Timer? _timer;
  int _secondsLeft = _resendCooldown;
  bool _busy = false;
  bool _invalidLength = false;
  bool _resent = false;
  AuthFailure? _error;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _secondsLeft = _resendCooldown);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) t.cancel();
      if (mounted) setState(() => _secondsLeft--);
    });
  }

  Future<void> _verify() async {
    final code = _controller.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _invalidLength = true);
      return;
    }
    setState(() {
      _busy = true;
      _invalidLength = false;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).verifyPhoneOtp(widget.phone, code);
      // Signed in: the router takes over.
    } catch (e) {
      if (mounted) setState(() => _error = authFailureOf(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _error = null;
      _resent = false;
    });
    try {
      await ref.read(authRepositoryProvider).sendPhoneOtp(widget.phone);
      if (mounted) setState(() => _resent = true);
      _startCooldown();
    } catch (e) {
      if (mounted) setState(() => _error = authFailureOf(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
        children: [
          Text(l10n.otpTitle, style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.otpSentTo(formatIndonesianMobile(widget.phone)),
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            style: AppTypography.money.copyWith(
              letterSpacing: AppSizes.otpLetterSpacing,
            ),
            onChanged: (value) {
              if (_invalidLength) setState(() => _invalidLength = false);
              if (value.length == 6 && !_busy) _verify();
            },
            onSubmitted: (_) => _verify(),
            decoration: InputDecoration(
              labelText: l10n.otpFieldLabel,
              errorText: _invalidLength ? l10n.otpInvalidLength : null,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _secondsLeft > 0 ? null : _resend,
              child: Text(
                _secondsLeft > 0
                    ? l10n.otpResendIn(_secondsLeft)
                    : l10n.otpResend,
              ),
            ),
          ),
          if (_resent) InlineMessage.info(text: l10n.otpResent),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            InlineMessage.error(text: _error!.message(l10n)),
          ],
        ],
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: BottomActionArea(
          children: [
            BusyFilledButton(
              label: l10n.otpVerifyButton,
              busyLabel: l10n.commonLoading,
              busy: _busy,
              onPressed: _verify,
            ),
          ],
        ),
      ),
    );
  }
}
