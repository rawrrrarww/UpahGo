import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// Which UpahGo logo file to show. Sources: `docs/brand/`.
enum BrandLogoVariant {
  /// Mark + wordmark in brand colors. Default on white or surface.
  color('assets/brand/upahgo_logo_color.png'),

  /// Mark + wordmark in ink (#212121). For one-color print or watermarks.
  ink('assets/brand/upahgo_logo_black.png'),

  /// Mark + wordmark in white. Only on burnt orange or photos.
  white('assets/brand/upahgo_logo_white.png'),

  /// Hand-U mark alone, brand colors. For headers and small spaces.
  mark('assets/brand/upahgo_mark_color.png');

  const BrandLogoVariant(this.assetPath);
  final String assetPath;
}

/// The UpahGo logo with a TalkBack label ("UpahGo").
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.variant = BrandLogoVariant.color,
    required this.height,
  });

  final BrandLogoVariant variant;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      variant.assetPath,
      height: height,
      fit: BoxFit.contain,
      semanticLabel: AppLocalizations.of(context).appTitle,
    );
  }
}
