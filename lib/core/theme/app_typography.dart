import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Type scale, mapped onto Material 3 text roles.
///
/// Sizes are logical pixels that scale with the system font size (sp).
abstract final class AppTypography {
  static const fontFamily = 'PlusJakartaSans';

  /// Rare: splash title and key results ("Upahmu sudah aman").
  static const display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w800,
    height: 1.25,
    letterSpacing: -0.32,
    color: AppColors.ink,
  );

  /// Screen titles and onboarding questions. One per screen.
  static const headline = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.33,
    color: AppColors.ink,
  );

  /// Job card titles and section titles.
  static const title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.33,
    color: AppColors.ink,
  );

  /// Sub-sections and names.
  static const titleSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.375,
    color: AppColors.ink,
  );

  /// Default body text. Body text is never below 16.
  static const bodyLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.ink,
  );

  /// Supporting facts (distance, timestamps). Smallest size in the app.
  static const body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.43,
    color: AppColors.ink,
  );

  /// Send time inside a chat bubble, tucked beside the text like a
  /// messenger app. The one place smaller than [body].
  static const chatTime = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.33,
  );

  /// Rating box over a chat photo ("4,7"). Tiny like a badge count.
  static const ratingBadge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    height: 1.4,
    color: AppColors.ink,
  );

  /// Primary and secondary buttons: 16 bold, like mainstream Android apps
  /// (owner's call 2026-12-15, replacing the 18 sp "Big Button Rule").
  static const labelButton = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.25,
  );

  /// Top bar titles: one step under [headline], so the bar stays light.
  static const appBarTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    height: 1.3,
    color: AppColors.ink,
  );

  /// Chips, badges, text buttons.
  static const label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.43,
  );

  /// Navigation bar labels.
  static const labelNav = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.38,
  );

  /// Wage amounts ("Rp 150.000"), tabular figures.
  static const money = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    height: 1.27,
    color: AppColors.ink,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const textTheme = TextTheme(
    displaySmall: display,
    headlineSmall: headline,
    titleLarge: title,
    titleMedium: titleSmall,
    bodyLarge: bodyLarge,
    bodyMedium: body,
    labelLarge: labelButton,
    labelMedium: label,
    labelSmall: labelNav,
  );
}
