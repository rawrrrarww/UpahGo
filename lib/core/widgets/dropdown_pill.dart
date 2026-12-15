import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// One choice in a [DropdownPill] menu.
class DropdownChoice<T> {
  const DropdownChoice(this.value, this.label, {this.icon, this.iconColor});

  final T value;
  final String label;
  final IconData? icon;
  final Color? iconColor;
}

/// A filter as a pill with a caret that opens a menu under it. The pill
/// names the current choice; it turns Pale
/// Orange while it narrows the list ([active]), so a filter that is on is
/// never shown by colour alone: its label says what is chosen.
class DropdownPill<T> extends StatelessWidget {
  const DropdownPill({
    super.key,
    required this.label,
    required this.value,
    required this.choices,
    required this.onSelected,
    this.icon,
    this.iconColor,
    this.active = false,
    this.tooltip,
    this.dense = false,
  });

  /// Tighter padding and caret, for several filters beside a title.
  final bool dense;

  /// What the pill says: the chosen option, or the filter's name.
  final String label;
  final T value;
  final List<DropdownChoice<T>> choices;
  final ValueChanged<T> onSelected;
  final IconData? icon;
  final Color? iconColor;
  final bool active;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final foreground = active ? AppColors.white : AppColors.ink;
    return PopupMenuButton<T>(
      tooltip: tooltip ?? label,
      initialValue: value,
      position: PopupMenuPosition.under,
      onSelected: onSelected,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      color: AppColors.white,
      itemBuilder: (context) => [
        for (final choice in choices)
          PopupMenuItem<T>(
            value: choice.value,
            child: Row(
              children: [
                if (choice.icon != null) ...[
                  Icon(
                    choice.icon,
                    size: AppSizes.factIcon,
                    color: choice.iconColor ?? AppColors.inkMuted,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Expanded(
                  child: Text(
                    choice.label,
                    style: AppTypography.bodyLarge.copyWith(
                      fontWeight: choice.value == value
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
                if (choice.value == value)
                  const Icon(
                    Icons.check,
                    size: AppSizes.factIcon,
                    color: AppColors.orangeText,
                  ),
              ],
            ),
          ),
      ],
      // A quiet filled chip (36 dp to look at, 48 dp to tap).
      child: Semantics(
        button: true,
        selected: active,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          child: Center(
            widthFactor: 1,
            child: Container(
              height: AppSizes.filterChip,
              padding: EdgeInsets.only(
                left: dense ? AppSpacing.sm - 2 : AppSpacing.sm,
                right: dense ? AppSpacing.xxs : AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: active ? AppColors.brandOrange : AppColors.white,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: active ? AppColors.brandOrange : AppColors.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      size: AppSizes.factIcon,
                      color: iconColor ?? foreground,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.label.copyWith(color: foreground),
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: dense ? AppSizes.chatTick + 2 : AppSizes.factIcon,
                    color: active ? AppColors.white : AppColors.brandOrange,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
