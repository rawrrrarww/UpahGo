import 'package:material_ui/material_ui.dart';

/// Color tokens. Bright orange leads; neutrals are warm, not grey.
abstract final class AppColors {
  // Orange
  /// The UpahGo orange: buttons, headers, active tabs, icons.
  static const brandOrange = Color(0xFFFF7A00);

  /// Lighter end of the header gradient and highlights.
  static const brightOrange = Color(0xFFFF9A1F);

  /// Stars and soft accents.
  static const softOrange = Color(0xFFFFB347);

  /// Tinted backgrounds: icon bubbles, selected rows, badges.
  static const paleOrange = Color(0xFFFFF0E0);

  /// Fill for primary buttons, FAB, progress (kept bright, never brown).
  static const burntOrange = Color(0xFFFF7A00);

  /// Orange text and icons on white: the logo's red-orange hand.
  static const orangeText = Color(0xFFD2470A);

  /// The header gradient: the two hands of the logo, bright to red-orange.
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF7A00), Color(0xFFD2470A)],
  );

  /// Soft orange-tinted shadow under white cards.
  static const cardShadow = [
    BoxShadow(color: Color(0x14FF7A00), blurRadius: 18, offset: Offset(0, 6)),
    BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 1)),
  ];

  // Neutral
  /// All body text, titles, and wage figures. Not pure black.
  static const ink = Color(0xFF2B2B2B);

  /// Secondary text.
  static const inkMuted = Color(0xFF7A7A7A);

  /// Secondary text on tinted backgrounds.
  static const inkMutedOnTint = Color(0xFF6E6259);

  /// Dividers and quiet edges, warm.
  static const border = Color(0xFFF0E6DC);

  /// Hairlines between rows.
  static const hairline = Color(0xFFF4ECE4);

  /// Fill of quiet controls on white.
  static const fill = Color(0xFFFFF5EC);

  /// Screen background: a warm off-white, so white cards stand out.
  static const surface = Color(0xFFFFF9F4);

  /// Cards, sheets, inputs, navigation bar.
  static const white = Color(0xFFFFFFFF);

  // Status (always paired with an icon and a word)
  static const success = Color(0xFF16A34A);
  static const successContainer = Color(0xFFE7F8EE);
  static const onSuccessContainer = Color(0xFF15803D);

  static const danger = Color(0xFFE5484D);
  static const dangerContainer = Color(0xFFFFECEC);
  static const onDangerContainer = Color(0xFFC92A2F);

  static const warning = Color(0xFFB7791F);
  static const warningContainer = Color(0xFFFFF6E0);
  static const onWarningContainer = Color(0xFF8A5A00);

  static const info = Color(0xFF2563EB);
}
