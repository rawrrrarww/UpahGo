import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../data/auth_repository.dart';
import '../logic/auth_providers.dart';
import '../logic/phone_number.dart';
import 'auth_messages.dart';

class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _controller = TextEditingController();
  bool _busy = false;
  bool _invalid = false;
  AuthFailure? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final phone = normalizeIndonesianMobile(_controller.text);
    if (phone == null) {
      setState(() => _invalid = true);
      return;
    }
    setState(() {
      _busy = true;
      _invalid = false;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendPhoneOtp(phone);
      if (mounted) context.push(AppRoutes.otp, extra: phone);
    } catch (e) {
      if (mounted) setState(() => _error = authFailureOf(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
        children: [
          Text(
            l10n.phoneTitle,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.send,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s\-]')),
              LengthLimitingTextInputFormatter(18),
            ],
            onChanged: (_) {
              if (_invalid) setState(() => _invalid = false);
            },
            onSubmitted: (_) => _send(),
            decoration: InputDecoration(
              labelText: l10n.phoneFieldLabel,
              hintText: l10n.phoneFieldHint,
              prefixText: '+62 ',
              errorText: _invalid ? l10n.phoneInvalid : null,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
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
              label: l10n.phoneSendButton,
              busyLabel: l10n.commonLoading,
              busy: _busy,
              onPressed: _send,
            ),
          ],
        ),
      ),
    );
  }
}
