import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../applications/logic/applications_providers.dart';
import '../../jobs/logic/job_feed_providers.dart';
import '../data/payment_repository.dart';
import '../logic/payment_providers.dart';

/// One Midtrans Snap payment link per job, valid for 60 minutes, never
/// re-issued (PRD 7.4, BR-05). The page opens inside the app; the status is
/// checked when it closes, when the app returns from an e-wallet, and by
/// polling while the screen is open. The webhook does the same server side.
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, required this.jobId});

  final String jobId;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen>
    with WidgetsBindingObserver {
  Timer? _tick;
  Timer? _poll;
  String? _status;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    _poll?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the Midtrans page: ask now, not at the next poll.
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _open(String url) async {
    final repository = ref.read(paymentRepositoryProvider);
    await ref.read(payPageOpenerProvider)(
      context,
      Uri.parse(url),
      () async => await repository.check(widget.jobId) == 'paid',
    );
    // Back from the Midtrans page: ask now, not at the next poll.
    if (mounted) await _check();
  }

  Future<void> _check() async {
    if (_status != null && _status != 'pending') return;
    try {
      final status = await ref
          .read(paymentRepositoryProvider)
          .check(widget.jobId);
      if (!mounted || status == 'pending') return;
      setState(() => _status = status);
      _poll?.cancel();
      ref.invalidate(jobDetailProvider(widget.jobId));
      ref.invalidate(myJobsProvider);
    } on Object {
      // Keep polling; the webhook may still deliver.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final qris = ref.watch(qrisProvider(widget.jobId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.payTitle)),
      body: AsyncBody<Qris>(
        value: qris,
        onRetry: () => ref.invalidate(qrisProvider(widget.jobId)),
        builder: (q) {
          final status = _status ?? q.status;
          final left = q.expiresAt.difference(_now);
          final expired =
              status == 'expired' ||
              status == 'cancelled' ||
              (status == 'pending' && left.isNegative);

          final List<Widget> body;
          if (status == 'paid') {
            body = [
              const SizedBox(height: AppSpacing.xxl),
              const Center(
                child: HeroIconBadge(icon: Icons.check_circle_outline),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.payPaidTitle,
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                formatRupiah(q.amount),
                textAlign: TextAlign.center,
                style: AppTypography.money,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.payPaidBody,
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge,
              ),
            ];
          } else if (expired) {
            body = [
              const SizedBox(height: AppSpacing.xxl),
              const Center(
                child: HeroIconBadge(icon: Icons.timer_off_outlined),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.payExpiredTitle,
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
              ),
              Text(
                l10n.payExpiredBody,
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge,
              ),
            ];
          } else {
            final mm = left.inMinutes.toString().padLeft(2, '0');
            final ss = (left.inSeconds % 60).toString().padLeft(2, '0');
            body = [
              Text(l10n.payTotal, style: textTheme.titleMedium),
              Text(formatRupiah(q.amount), style: AppTypography.money),
              const SizedBox(height: AppSpacing.md),
              if (q.payUrl != null)
                FilledButton.icon(
                  onPressed: () => _open(q.payUrl!),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(l10n.payChooseMethod),
                ),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.payCountdown('$mm:$ss'),
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              InlineMessage.info(text: l10n.payHow),
              const SizedBox(height: AppSpacing.xs),
              InlineMessage.warning(text: l10n.payOnce),
            ];
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.gutter,
                  ),
                  children: body,
                ),
              ),
              if (status == 'paid' || expired)
                BottomActionArea(
                  children: [
                    // While pending the status is checked on its own (page
                    // watcher, polling, app resume): no manual check button.
                    if (status == 'paid')
                      FilledButton(
                        onPressed: () => context.pop(),
                        child: Text(l10n.payDoneButton),
                      )
                    else if (expired)
                      FilledButton(
                        onPressed: () => context.pop(),
                        child: Text(l10n.postBackHome),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
