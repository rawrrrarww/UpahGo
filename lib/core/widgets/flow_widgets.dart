import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Thin progress bar for multi-step flows. Announced to TalkBack as
/// "Langkah x dari y".
class StepProgressBar extends StatelessWidget {
  const StepProgressBar({
    super.key,
    required this.step,
    required this.total,
    required this.semanticLabel,
  });

  final int step;
  final int total;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: LinearProgressIndicator(
          value: step / total,
          minHeight: AppSizes.stepBarHeight,
        ),
      ),
    );
  }
}

/// The one primary action of a screen, pinned to the bottom above the
/// keyboard and system bars.
class BottomActionArea extends StatelessWidget {
  const BottomActionArea({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        AppSpacing.gutter,
        AppSpacing.sm,
        AppSpacing.gutter,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        // Stacked buttons never touch.
        spacing: AppSpacing.xs,
        children: children,
      ),
    );
  }
}

/// Primary button that swaps its label for a spinner while busy, without
/// changing width.
class BusyFilledButton extends StatelessWidget {
  const BusyFilledButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.busyLabel,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final String? busyLabel;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final Widget child = busy
        ? Semantics(
            label: busyLabel ?? label,
            child: SizedBox.square(
              dimension: AppSizes.rowIcon,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: onPrimary,
              ),
            ),
          )
        : Text(label);
    return FilledButton.icon(
      onPressed: busy ? null : onPressed,
      icon: busy || icon == null ? null : Icon(icon),
      label: child,
      style: busy
          ? FilledButton.styleFrom(
              disabledBackgroundColor: AppColors.orangeText,
              disabledForegroundColor: onPrimary,
            )
          : null,
    );
  }
}

/// Round pale-orange badge with a big icon that leads a step screen.
class HeroIconBadge extends StatelessWidget {
  const HeroIconBadge({
    super.key,
    required this.icon,
    this.background = AppColors.paleOrange,
    this.foreground = AppColors.orangeText,
  });

  final IconData icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: AppSizes.heroBadge,
        height: AppSizes.heroBadge,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Icon(icon, size: AppSizes.heroBadgeIcon, color: foreground),
      ),
    );
  }
}

/// Icon + short text row for tips (icons always paired with words).
class TipRow extends StatelessWidget {
  const TipRow({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Icon(icon, size: AppSizes.rowIcon, color: AppColors.orangeText),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}

/// Inline message with an icon and words (never color alone).
class InlineMessage extends StatelessWidget {
  const InlineMessage.error({super.key, required this.text})
    : _icon = Icons.error_outline,
      _color = AppColors.danger;

  const InlineMessage.info({super.key, required this.text})
    : _icon = Icons.info_outline,
      _color = AppColors.inkMutedOnTint;

  const InlineMessage.warning({super.key, required this.text})
    : _icon = Icons.warning_amber_rounded,
      _color = AppColors.warning;

  const InlineMessage.success({super.key, required this.text})
    : _icon = Icons.verified_outlined,
      _color = AppColors.onSuccessContainer;

  final String text;
  final IconData _icon;
  final Color _color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_icon, size: AppSizes.rowIcon, color: _color),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: _color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks before something is removed or sent, so a slip of the thumb loses
/// nothing. True only when [confirm] is pressed. Texts come from the caller
/// (ARB).
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  required String cancel,
  bool destructive = false,
}) async {
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: AppColors.danger)
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return sure == true;
}

enum StatusTone { neutral, success, danger, warning }

/// Status Badge: a 28dp pill with an icon and one or two words,
/// coloured by its `-container` pair, never by colour alone.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.text,
    required this.icon,
    this.tone = StatusTone.neutral,
  });

  final String text;
  final IconData icon;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      StatusTone.success => (
        AppColors.successContainer,
        AppColors.onSuccessContainer,
      ),
      StatusTone.danger => (
        AppColors.dangerContainer,
        AppColors.onDangerContainer,
      ),
      StatusTone.warning => (
        AppColors.warningContainer,
        AppColors.onWarningContainer,
      ),
      StatusTone.neutral => (AppColors.paleOrange, AppColors.orangeText),
    };
    return Container(
      height: AppSizes.badgeHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSizes.tagIcon, color: foreground),
          const SizedBox(width: AppSpacing.xxs),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
