import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/app_localizations.dart';
import '../../applications/ui/action_messages.dart';
import '../../auth/logic/auth_providers.dart';
import '../../invitations/logic/invitations_providers.dart';
import '../../jobs/logic/job_feed_providers.dart';
import '../../verification/logic/verification_providers.dart';
import '../../verification/logic/verification_status.dart';
import '../../wallet/logic/wallet_models.dart';
import '../../wallet/logic/wallet_providers.dart';
import '../../wallet/ui/wallet_screen.dart';
import '../logic/profile_providers.dart';
import '../logic/profile_stats.dart';

/// Profil tab: who I am, my balance, preferences, track record, data rights.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _setGreenInterest(
    BuildContext context,
    WidgetRef ref,
    bool value,
  ) async {
    try {
      await ref.read(profileRepositoryProvider).setGreenInterest(value);
      ref.invalidate(myProfileStatsProvider);
      // Green interest changes the "Untukmu" ranking (F-AI-04).
      ref.invalidate(jobFeedProvider);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).profileSaveFailed)),
      );
    }
  }

  Future<void> _setJobTypes(
    BuildContext context,
    WidgetRef ref,
    Set<String> types,
  ) async {
    try {
      await ref.read(profileRepositoryProvider).setPreferredJobTypes(types);
      ref.invalidate(myProfileStatsProvider);
      ref.invalidate(jobFeedProvider);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).profileSaveFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(myVerificationStatusProvider).value;
    final stats = ref.watch(myProfileStatsProvider);
    final me = stats.value;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        children: [
          // Orange header with me, the track record card over its edge.
          Stack(
            children: [
              Column(
                children: [
                  GradientHeader(
                    title: l10n.navProfile,
                    leading: _Me(stats: me, status: status),
                    overlap: AppSizes.statsCard / 2,
                  ),
                  const SizedBox(height: AppSizes.statsCard / 2),
                ],
              ),
              Positioned(
                left: AppSpacing.md,
                right: AppSpacing.md,
                bottom: 0,
                height: AppSizes.statsCard,
                child: _StatsCard(stats: me),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              0,
            ),
            child: _WalletCard(),
          ),
          ...switch (stats) {
            AsyncData(:final value) => _sections(context, ref, l10n, value),
            AsyncError() => [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: InlineMessage.error(text: l10n.profileStatsFailed),
              ),
              TextButton(
                onPressed: () => ref.invalidate(myProfileStatsProvider),
                child: Text(l10n.commonRetry),
              ),
            ],
            _ => [const QuietLoader()],
          },
          _Group(
            title: l10n.profileSectionOther,
            children: [
              if (me?.isAdmin ?? false)
                _MenuTile(
                  icon: Icons.admin_panel_settings_rounded,
                  title: l10n.adminTitle,
                  onTap: () => context.push(AppRoutes.admin),
                ),
              _MenuTile(
                icon: Icons.logout_rounded,
                title: l10n.commonSignOut,
                danger: true,
                onTap: () => ref.read(authRepositoryProvider).signOut(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Akun, then Preferensi kerja, each a white card of rows.
  List<Widget> _sections(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    ProfileStats stats,
  ) => [
    _Group(
      title: l10n.profileSectionAccount,
      children: [
        // "Ubah profil" lives inside Data saya: one place for my data.
        _MenuTile(
          icon: Icons.badge_rounded,
          title: l10n.myDataTitle,
          onTap: () => context.push(AppRoutes.myData),
        ),
        _MenuTile(
          icon: Icons.photo_library_rounded,
          title: l10n.portfolioTitle,
          onTap: () => context.push(AppRoutes.portfolio),
        ),
        _MenuTile(
          icon: Icons.star_rounded,
          title: l10n.myReviews,
          onTap: () => context.push(AppRoutes.myReviews),
        ),
      ],
    ),
    _Group(
      title: l10n.profileSectionWork,
      children: [
        // F-AI-04 preference: at least one type stays selected.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              const IconBubble(
                icon: Icons.work_rounded,
                size: AppSizes.menuIcon,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.profileJobTypes,
                  style: AppTypography.bodyLarge,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md + AppSizes.menuIcon + AppSpacing.sm,
            0,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Wrap(
            spacing: AppSpacing.xs,
            children: [
              for (final (type, label) in [
                ('daily', l10n.jobTypeDaily),
                ('contract', l10n.jobTypeContract),
              ])
                FilterChip(
                  label: Text(label),
                  selected: stats.preferredJobTypes.contains(type),
                  onSelected: (on) {
                    final next = {...stats.preferredJobTypes};
                    on ? next.add(type) : next.remove(type);
                    if (next.isNotEmpty) _setJobTypes(context, ref, next);
                  },
                ),
            ],
          ),
        ),
        // F-AI-08: workers may turn automatic invitations off.
        _SwitchTile(
          icon: Icons.mail_rounded,
          title: l10n.inviteAcceptSetting,
          value: ref.watch(acceptsInvitationsProvider).value ?? true,
          onChanged: (value) async {
            await runAction(
              context,
              () => ref
                  .read(invitationsRepositoryProvider)
                  .setAcceptsInvitations(value),
            );
            ref.invalidate(acceptsInvitationsProvider);
          },
        ),
        _SwitchTile(
          icon: Icons.eco_rounded,
          green: true,
          title: l10n.profileGreenInterest,
          value: stats.greenInterest,
          onChanged: (value) => _setGreenInterest(context, ref, value),
        ),
      ],
    ),
  ];
}

/// Photo with a white ring, name, area, and badges, in white on orange.
class _Me extends StatelessWidget {
  const _Me({required this.stats, required this.status});

  final ProfileStats? stats;
  final VerificationStatus? status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stats = this.stats;
    final status = this.status;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
            ),
            child: Semantics(
              label: l10n.profilePhotoLabel,
              image: true,
              child: UserAvatar(
                url: stats?.avatarUrl,
                size: AppSizes.posterAvatar + AppSpacing.xs,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (stats != null && stats.fullName.isNotEmpty)
                  Text(
                    stats.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                if (stats?.district?.isNotEmpty ?? false)
                  Row(
                    children: [
                      Icon(
                        Icons.place_rounded,
                        size: AppSizes.tagIcon,
                        color: AppColors.white.withValues(alpha: 0.9),
                      ),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          stats!.district!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body.copyWith(
                            color: AppColors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xxs,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    if (status != null) _StatusPill(status: status),
                    if (stats?.isGreenContributor ?? false)
                      _GreenContributorBadge(count: stats!.greenJobsCompleted),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Rating, reviews and finished jobs over the header's edge; each opens its
/// page.
class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats});

  final ProfileStats? stats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stats = this.stats;
    final rated =
        stats != null && stats.ratingAvg != null && stats.ratingCount > 0;
    void reviews() => context.push(AppRoutes.myReviews);
    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          _Stat(
            value: rated
                ? stats.ratingAvg!.toStringAsFixed(1).replaceAll('.', ',')
                : '-',
            label: l10n.profileStatRating,
            star: rated,
            onTap: reviews,
          ),
          const _StatDivider(),
          _Stat(
            value: '${stats?.ratingCount ?? 0}',
            label: l10n.profileStatReviews,
            onTap: reviews,
          ),
          const _StatDivider(),
          _Stat(
            value: '${stats?.jobsCompleted ?? 0}',
            label: l10n.profileStatDone,
            onTap: () => context.go('${AppRoutes.work}?tab=applied'),
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: AppSpacing.xl, color: AppColors.hairline);
}

/// My balance: amount, history, and "Tarik saldo".
class _WalletCard extends ConsumerWidget {
  const _WalletCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final balance = ref.watch(walletBalanceProvider);
    final amount = balance.value;
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconBubble(icon: Icons.account_balance_wallet_rounded),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.walletTitle,
                      style: AppTypography.chatTime.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                    if (amount != null)
                      Text(
                        formatRupiah(amount),
                        style: AppTypography.title.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    else if (balance.hasError)
                      Text(
                        l10n.walletBalanceFailed,
                        style: AppTypography.body.copyWith(
                          color: AppColors.danger,
                        ),
                      )
                    else
                      const QuietLoader(),
                  ],
                ),
              ),
              if (balance.hasError)
                TextButton(
                  onPressed: () => ref.invalidate(walletBalanceProvider),
                  child: Text(l10n.commonRetry),
                )
              else ...[
                IconButton(
                  tooltip: l10n.walletHistoryTitle,
                  color: AppColors.brandOrange,
                  onPressed: () => context.push(AppRoutes.wallet),
                  icon: const Icon(Icons.receipt_long_rounded),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, AppSizes.overlayButton),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    textStyle: AppTypography.label,
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  onPressed: amount == null || amount < minPayout
                      ? null
                      : () => showPayoutSheet(context, ref, amount),
                  child: Text(l10n.walletWithdraw),
                ),
              ],
            ],
          ),
          if (amount != null && amount < minPayout)
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.xs,
                left: AppSizes.iconBubble + AppSpacing.sm,
              ),
              child: Text(
                l10n.walletMinimum(formatRupiah(minPayout)),
                style: AppTypography.chatTime.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A titled white card of rows on the profile page.
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(title: title),
      SoftCard(
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0)
                const Divider(
                  indent: AppSpacing.md + AppSizes.menuIcon + AppSpacing.sm,
                ),
              child,
            ],
          ],
        ),
      ),
    ],
  );
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          IconBubble(
            icon: icon,
            size: AppSizes.menuIcon,
            background: danger
                ? AppColors.dangerContainer
                : AppColors.paleOrange,
            foreground: danger ? AppColors.danger : AppColors.brandOrange,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              title,
              style: AppTypography.bodyLarge.copyWith(
                color: danger ? AppColors.danger : AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (!danger)
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.softOrange,
            ),
        ],
      ),
    ),
  );
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.green = false,
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool green;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.xxs,
      AppSpacing.xs,
      AppSpacing.xxs,
    ),
    child: Row(
      children: [
        IconBubble(
          icon: icon,
          size: AppSizes.menuIcon,
          background: green ? AppColors.successContainer : AppColors.paleOrange,
          foreground: green ? AppColors.success : AppColors.brandOrange,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            title,
            style: AppTypography.bodyLarge.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Switch(value: value, onChanged: onChanged),
      ],
    ),
  );
}

/// One number of the track record ("4,5 ★ Rating") that opens its page.
class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    required this.onTap,
    this.star = false,
  });

  final String value;
  final String label;
  final VoidCallback onTap;
  final bool star;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Semantics(
        button: true,
        label: '$label: $value',
        excludeSemantics: true,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: AppTypography.title.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (star) ...[
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.star_rounded,
                    size: AppSizes.factIcon,
                    color: AppColors.brightOrange,
                  ),
                ],
              ],
            ),
            Text(
              label,
              style: AppTypography.chatTime.copyWith(color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
    ),
  );
}

/// "Akun terverifikasi" as a see-through white pill on the orange header.
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final VerificationStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final verified = status == VerificationStatus.verified;
    return TintBadge(
      text: switch (status) {
        VerificationStatus.verified => l10n.profileStatusVerified,
        VerificationStatus.pendingReview => l10n.profileStatusPending,
        VerificationStatus.rejected => l10n.profileStatusRejected,
        VerificationStatus.unverified => l10n.profileStatusUnverified,
      },
      icon: verified ? Icons.verified_rounded : Icons.shield_outlined,
      color: AppColors.white,
      background: AppColors.white.withValues(alpha: 0.24),
    );
  }
}

/// "Kontributor Hijau" with the number of finished green jobs (PRD 7.9).
class _GreenContributorBadge extends StatelessWidget {
  const _GreenContributorBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => TintBadge(
    text: AppLocalizations.of(context).profileGreenContributor(count),
    icon: Icons.eco_rounded,
    color: AppColors.onSuccessContainer,
    background: AppColors.successContainer,
  );
}
