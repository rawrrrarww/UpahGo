import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../applications/data/applications_repository.dart';
import '../logic/wallet_models.dart';
import '../logic/wallet_providers.dart';

/// Saldo UpahGo: balance, history, and withdrawal (PRD 7.5, BR-12).
class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  String _entryText(AppLocalizations l10n, WalletEntry e) => switch (e.type) {
    'wage_release' => l10n.walletWage,
    'refund' => l10n.walletRefund,
    'payout' => l10n.walletPayout,
    'payment' => l10n.walletPayment,
    _ => l10n.walletPayoutReversal,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final balance = ref.watch(walletBalanceProvider);
    final history = ref.watch(walletHistoryProvider);
    void reload() {
      ref.invalidate(walletBalanceProvider);
      ref.invalidate(walletHistoryProvider);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.walletTitle)),
      body: RefreshIndicator(
        onRefresh: () async => reload(),
        child: AsyncBody<int>(
          value: balance,
          onRetry: reload,
          builder: (amount) => ListView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            children: [
              // The balance on an orange card, like an e-wallet.
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg - 4),
                decoration: BoxDecoration(
                  gradient: AppColors.heroGradient,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.walletBalance,
                      style: AppTypography.body.copyWith(
                        color: AppColors.white.withValues(alpha: 0.9),
                      ),
                    ),
                    Text(
                      formatRupiah(amount),
                      style: AppTypography.display.copyWith(
                        color: AppColors.white,
                        fontSize: 30,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.white,
                        foregroundColor: AppColors.orangeText,
                        disabledBackgroundColor: AppColors.white.withValues(
                          alpha: 0.35,
                        ),
                        disabledForegroundColor: AppColors.white,
                      ),
                      onPressed: amount < minPayout
                          ? null
                          : () => showPayoutSheet(context, ref, amount),
                      icon: const Icon(Icons.north_east_rounded),
                      label: Text(l10n.walletWithdraw),
                    ),
                    if (amount < minPayout)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Text(
                          l10n.walletMinimum(formatRupiah(minPayout)),
                          textAlign: TextAlign.center,
                          style: AppTypography.chatTime.copyWith(
                            color: AppColors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SectionTitle(
                title: l10n.walletHistory,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xxs,
                  AppSpacing.lg,
                  AppSpacing.xxs,
                  AppSpacing.sm,
                ),
              ),
              ...switch (history) {
                AsyncData(:final value) when value.isEmpty => [
                  EmptyState(
                    icon: Icons.receipt_long_rounded,
                    text: l10n.walletEmpty,
                  ),
                ],
                AsyncData(:final value) => [
                  SoftCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, e) in value.indexed) ...[
                          if (i > 0)
                            const Divider(
                              indent:
                                  AppSpacing.md +
                                  AppSizes.menuIcon +
                                  AppSpacing.sm,
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            child: Row(
                              children: [
                                IconBubble(
                                  size: AppSizes.menuIcon,
                                  icon: e.amount > 0
                                      ? Icons.south_west_rounded
                                      : Icons.north_east_rounded,
                                  background: e.amount > 0
                                      ? AppColors.successContainer
                                      : AppColors.paleOrange,
                                  foreground: e.amount > 0
                                      ? AppColors.success
                                      : AppColors.brandOrange,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _entryText(l10n, e),
                                        style: AppTypography.label,
                                      ),
                                      Text(
                                        [
                                          if (e.jobTitle != null) e.jobTitle!,
                                          formatDate(e.createdAt),
                                        ].join(dotSep),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.chatTime.copyWith(
                                          color: AppColors.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${e.amount > 0 ? '+' : '−'}'
                                  '${formatRupiah(e.amount.abs())}',
                                  style: AppTypography.label.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: e.amount > 0
                                        ? AppColors.success
                                        : AppColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                AsyncError() => [
                  InlineMessage.error(text: l10n.walletHistoryFailed),
                ],
                _ => [const QuietLoader()],
              },
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}

/// The withdraw form; reloads balance and history once a payout is sent.
/// Shared by the wallet screen and the balance card on Profil.
Future<void> showPayoutSheet(
  BuildContext context,
  WidgetRef ref,
  int balance,
) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _PayoutSheet(balance: balance),
  );
  if (sent == true && context.mounted) {
    ref.invalidate(walletBalanceProvider);
    ref.invalidate(walletHistoryProvider);
  }
}

class _PayoutSheet extends ConsumerStatefulWidget {
  const _PayoutSheet({required this.balance});

  final int balance;

  @override
  ConsumerState<_PayoutSheet> createState() => _PayoutSheetState();
}

class _PayoutSheetState extends ConsumerState<_PayoutSheet> {
  final _amount = TextEditingController();
  final _account = TextEditingController();
  final _name = TextEditingController();
  PayoutDestination _destination = PayoutDestination.bank;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // BR-12: the account must be in the KTP name.
    ref.read(walletRepositoryProvider).myName().then((name) {
      if (mounted && _name.text.isEmpty) _name.text = name;
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _amount.dispose();
    _account.dispose();
    _name.dispose();
    super.dispose();
  }

  int? get _value => int.tryParse(_amount.text);

  bool get _valid =>
      _value != null &&
      _value! >= minPayout &&
      _value! <= widget.balance &&
      _account.text.replaceAll(RegExp(r'\D'), '').length >= 4 &&
      _name.text.trim().isNotEmpty;

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(walletRepositoryProvider)
          .requestPayout(
            amount: _value!,
            destination: _destination,
            name: _name.text,
            accountNumber: _account.text,
          );
      if (mounted) Navigator.pop(context, true);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = switch (e is ActionException ? e.code : '') {
          'name_mismatch' => l10n.walletNameMismatch,
          'insufficient_balance' => l10n.walletInsufficient,
          'below_minimum' => l10n.walletMinimum(formatRupiah(minPayout)),
          'not_verified' => l10n.errNotVerified,
          _ => l10n.postFailed,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void changed(_) => setState(() {});
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.walletWithdraw,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<PayoutDestination>(
              segments: [
                ButtonSegment(
                  value: PayoutDestination.bank,
                  label: Text(l10n.walletBank),
                ),
                ButtonSegment(
                  value: PayoutDestination.ewallet,
                  label: Text(l10n.walletEwallet),
                ),
              ],
              selected: {_destination},
              onSelectionChanged: (s) => setState(() => _destination = s.first),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('payoutAmount'),
              controller: _amount,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: changed,
              decoration: InputDecoration(
                labelText: l10n.walletAmount,
                prefixText: 'Rp ',
                helperText: l10n.walletAmountHint(
                  formatRupiah(minPayout),
                  formatRupiah(widget.balance),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('payoutAccount'),
              controller: _account,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: changed,
              decoration: InputDecoration(
                labelText: _destination == PayoutDestination.bank
                    ? l10n.walletAccountBank
                    : l10n.walletAccountEwallet,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('payoutName'),
              controller: _name,
              onChanged: changed,
              decoration: InputDecoration(
                labelText: l10n.walletName,
                helperText: l10n.walletNameHint,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            InlineMessage.info(text: l10n.walletSimulated),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.xs),
              InlineMessage.error(text: _error!),
            ],
            const SizedBox(height: AppSpacing.sm),
            BusyFilledButton(
              label: l10n.walletWithdraw,
              busyLabel: l10n.commonLoading,
              busy: _busy,
              onPressed: _valid ? _send : null,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}
