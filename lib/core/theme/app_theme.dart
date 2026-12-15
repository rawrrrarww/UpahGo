import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// The single, light-only UpahGo theme: bright orange on warm white, white
/// cards with soft shadows, rounded controls.
abstract final class AppTheme {
  static const colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.brandOrange,
    onPrimary: AppColors.white,
    primaryContainer: AppColors.paleOrange,
    onPrimaryContainer: AppColors.orangeText,
    secondary: AppColors.orangeText,
    onSecondary: AppColors.white,
    secondaryContainer: AppColors.paleOrange,
    onSecondaryContainer: AppColors.orangeText,
    tertiary: AppColors.success,
    onTertiary: AppColors.white,
    tertiaryContainer: AppColors.successContainer,
    onTertiaryContainer: AppColors.onSuccessContainer,
    error: AppColors.danger,
    onError: AppColors.white,
    errorContainer: AppColors.dangerContainer,
    onErrorContainer: AppColors.onDangerContainer,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.inkMuted,
    surfaceContainerLowest: AppColors.white,
    surfaceContainerLow: AppColors.white,
    surfaceContainer: AppColors.white,
    surfaceContainerHigh: AppColors.white,
    surfaceContainerHighest: AppColors.white,
    outline: AppColors.border,
    outlineVariant: AppColors.hairline,
    shadow: Color(0x33FF7A00),
    scrim: AppColors.ink,
    inverseSurface: AppColors.ink,
    onInverseSurface: AppColors.white,
    inversePrimary: AppColors.softOrange,
    surfaceTint: Colors.transparent,
  );

  static final ThemeData light = _build();

  static ThemeData _build() {
    const stadium = StadiumBorder();
    const rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.button)),
    );
    const buttonSize = Size(AppSizes.minTouchTarget, AppSizes.buttonHeight);
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.lg);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      fontFamily: AppTypography.fontFamily,
      textTheme: AppTypography.textTheme,
      scaffoldBackgroundColor: AppColors.surface,
      iconTheme: const IconThemeData(color: AppColors.ink),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.appBarTitle,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(buttonSize),
          padding: const WidgetStatePropertyAll(buttonPadding),
          shape: const WidgetStatePropertyAll(rounded),
          textStyle: const WidgetStatePropertyAll(AppTypography.labelButton),
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return AppColors.border;
            if (states.contains(WidgetState.pressed)) {
              return AppColors.orangeText;
            }
            return AppColors.brandOrange;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.inkMuted;
            }
            return AppColors.white;
          }),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(buttonSize),
          padding: const WidgetStatePropertyAll(buttonPadding),
          shape: const WidgetStatePropertyAll(rounded),
          textStyle: const WidgetStatePropertyAll(AppTypography.labelButton),
          backgroundColor: const WidgetStatePropertyAll(AppColors.white),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.inkMuted;
            }
            return AppColors.orangeText;
          }),
          side: WidgetStateProperty.resolveWith((states) {
            final color = states.contains(WidgetState.disabled)
                ? AppColors.border
                : AppColors.brandOrange;
            return BorderSide(color: color, width: 1.2);
          }),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.orangeText,
          minimumSize: const Size(
            AppSizes.minTouchTarget,
            AppSizes.minTouchTarget,
          ),
          textStyle: AppTypography.label,
          shape: rounded,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.brandOrange,
        foregroundColor: AppColors.white,
        extendedTextStyle: AppTypography.labelButton,
        elevation: 4,
        highlightElevation: 6,
        shape: StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        labelStyle: AppTypography.bodyLarge,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintStyle: AppTypography.bodyLarge.copyWith(color: AppColors.inkMuted),
        errorStyle: AppTypography.body.copyWith(color: AppColors.danger),
        border: _inputBorder(AppColors.border, 1),
        enabledBorder: _inputBorder(AppColors.border, 1),
        focusedBorder: _inputBorder(AppColors.brandOrange, 1.5),
        errorBorder: _inputBorder(AppColors.danger, 1),
        focusedErrorBorder: _inputBorder(AppColors.danger, 1.5),
        disabledBorder: _inputBorder(AppColors.hairline, 1),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.white,
        selectedColor: AppColors.brandOrange,
        checkmarkColor: AppColors.white,
        labelStyle: AppTypography.label.copyWith(color: AppColors.ink),
        secondaryLabelStyle: AppTypography.label.copyWith(
          color: AppColors.white,
        ),
        side: const BorderSide(color: AppColors.border),
        shape: stadium,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        showCheckmark: false,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
          side: BorderSide(color: AppColors.hairline),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
        titleTextStyle: AppTypography.bodyLarge,
        subtitleTextStyle: AppTypography.body,
        iconColor: AppColors.orangeText,
        minLeadingWidth: AppSpacing.lg,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.orangeText,
        unselectedLabelColor: AppColors.inkMuted,
        labelStyle: AppTypography.label.copyWith(fontSize: 15),
        unselectedLabelStyle: AppTypography.label.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        indicatorColor: AppColors.brandOrange,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: AppColors.hairline,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.hairline,
        thickness: 1,
        space: 1,
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.brandOrange
              : AppColors.border,
        ),
        thumbColor: const WidgetStatePropertyAll(AppColors.white),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: AppSizes.navBarHeight,
        labelPadding: const EdgeInsets.only(top: 2),
        indicatorColor: AppColors.paleOrange,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return AppTypography.labelNav.copyWith(
            color: selected ? AppColors.orangeText : AppColors.inkMuted,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final color = states.contains(WidgetState.selected)
              ? AppColors.brandOrange
              : AppColors.inkMuted;
          return IconThemeData(color: color);
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: AppTypography.body.copyWith(color: AppColors.white),
        actionTextColor: AppColors.softOrange,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
        ),
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: AppColors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: Color(0x33FF7A00),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.card),
          ),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.brandOrange,
        linearTrackColor: AppColors.paleOrange,
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.button)),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
