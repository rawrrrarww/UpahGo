import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/async_views.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/profile_providers.dart';
import '../logic/profile_stats.dart';

/// "Data saya" (PRD Bab 10, UU PDP): see what is stored, fix it through
/// "Ubah profil", or delete the account.
class MyDataScreen extends ConsumerStatefulWidget {
  const MyDataScreen({super.key});

  @override
  ConsumerState<MyDataScreen> createState() => _MyDataScreenState();
}

class _MyDataScreenState extends ConsumerState<MyDataScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(profileRepositoryProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    DeletionBlocker? blocker;
    try {
      blocker = await repository.deletionBlocker();
    } on Object {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = l10n.postFailed;
        });
      }
      return;
    }
    if (!mounted) return;
    if (blocker != null) {
      setState(() {
        _busy = false;
        _error = blocker == DeletionBlocker.balanceNotEmpty
            ? l10n.deleteBlockedBalance
            : l10n.deleteBlockedWork;
      });
      return;
    }
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteConfirmTitle),
        content: Text(l10n.deleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.trustCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.deleteButton),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) {
      setState(() => _busy = false);
      return;
    }
    try {
      // Signing out sends the router back to the welcome screen.
      await repository.deleteAccount();
    } on Object {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = l10n.postFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(myDataProvider);
    final avatar = ref.watch(myProfileStatsProvider).value?.avatarUrl;

    // Icon, then the label over its value.
    Widget item(IconData icon, String label, String? value) {
      final empty = value == null || value.isEmpty;
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBubble(icon: icon, size: AppSizes.menuIcon),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTypography.chatTime.copyWith(
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    empty ? '-' : value,
                    style: AppTypography.bodyLarge.copyWith(
                      color: empty ? AppColors.inkMuted : AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    Widget group(List<Widget> rows) => SoftCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0)
              const Divider(
                indent: AppSpacing.md + AppSizes.menuIcon + AppSpacing.sm,
              ),
            row,
          ],
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.myDataTitle)),
      body: AsyncBody<MyData>(
        value: data,
        onRetry: () => ref.invalidate(myDataProvider),
        builder: (d) => ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          children: [
            // Who I am, with the one way to change it.
            SoftCard(
              child: Row(
                children: [
                  UserAvatar(url: avatar, size: AppSizes.posterAvatar),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.title.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (d.district?.isNotEmpty ?? false)
                          Text(
                            d.district!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.body.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                        const SizedBox(height: AppSpacing.xs),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, AppSizes.overlayButton),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                            textStyle: AppTypography.label,
                            tapTargetSize: MaterialTapTargetSize.padded,
                          ),
                          onPressed: () => context.push(AppRoutes.editProfile),
                          icon: const Icon(
                            Icons.edit_rounded,
                            size: AppSizes.factIcon,
                          ),
                          label: Text(l10n.profileEdit),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SectionTitle(
              title: l10n.myDataAboutSection,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxs,
                AppSpacing.lg,
                AppSpacing.xxs,
                AppSpacing.sm,
              ),
            ),
            group([
              item(Icons.notes_rounded, l10n.myDataAbout, d.about),
              item(
                Icons.school_rounded,
                l10n.myDataEducation,
                d.educationLevel,
              ),
              item(Icons.badge_rounded, l10n.myDataKtp, l10n.myDataKtpValue),
            ]),
            SectionTitle(
              title: l10n.myDataWorkSection,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxs,
                AppSpacing.lg,
                AppSpacing.xxs,
                AppSpacing.sm,
              ),
            ),
            group([
              item(
                Icons.handyman_rounded,
                l10n.myDataSkills,
                d.skills.join(', '),
              ),
              item(
                Icons.work_history_rounded,
                l10n.myDataExperiences,
                d.experiences.join(', '),
              ),
              item(
                Icons.workspace_premium_rounded,
                l10n.myDataCertifications,
                d.certifications.join(', '),
              ),
            ]),
            const SizedBox(height: AppSpacing.lg),
            if (_error != null) ...[
              InlineMessage.error(text: _error!),
              const SizedBox(height: AppSpacing.xs),
            ],
            // Deleting is out of the way; the dialog explains it.
            Center(
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: _busy ? null : _delete,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: AppSizes.factIcon,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_outline_rounded),
                label: Text(l10n.deleteButton),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
