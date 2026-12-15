import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'brand_logo.dart';

/// Loading indicator: the UpahGo mark and the word "UpahGo" take turns in the
/// middle, over a blurred, lightly frosted backdrop. With reduced motion the
/// mark stays still. Replaces page-level spinners; buttons keep their own.
class BrandLoader extends StatefulWidget {
  const BrandLoader({super.key, this.blur = true, this.intro = false});

  /// Inline loaders inside a section skip the blurred backdrop.
  const BrandLoader.inline({super.key, this.intro = false}) : blur = false;

  final bool blur;

  /// Opens with a bigger mark that shrinks to size before the swapping
  /// starts (sign-in and the first home load).
  final bool intro;

  /// How big the mark starts, relative to its loader size.
  static const introScale = AppSizes.heroBadge / AppSizes.loaderFace;
  static const introDuration = Duration(milliseconds: 700);

  /// How long each of the two faces stays before they swap.
  static const swapEvery = Duration(seconds: 1);

  /// The cross-fade between faces: long enough to read as smooth.
  static const fade = Duration(milliseconds: 450);

  @override
  State<BrandLoader> createState() => _BrandLoaderState();
}

class _BrandLoaderState extends State<BrandLoader>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  bool _showWord = false;
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: BrandLoader.introDuration,
  );
  late final Animation<double> _scale = Tween<double>(
    begin: BrandLoader.introScale,
    end: 1,
  ).animate(CurvedAnimation(parent: _intro, curve: Curves.easeOutCubic));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    _timer = null;
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
      return;
    }
    if (widget.intro && !_intro.isCompleted) {
      _intro.forward().whenComplete(_startSwapping);
    } else {
      _intro.value = 1;
      _startSwapping();
    }
  }

  void _startSwapping() {
    if (!mounted || _timer != null) return;
    _timer = Timer.periodic(
      BrandLoader.swapEvery,
      (_) => setState(() => _showWord = !_showWord),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final face = SizedBox(
      height: AppSizes.loaderFace,
      child: Center(
        child: AnimatedSwitcher(
          duration: BrandLoader.fade,
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          // Fade with a slight grow, so the swap feels soft, not a cut.
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1).animate(animation),
              child: child,
            ),
          ),
          child: _showWord
              ? Text(
                  l10n.brandName,
                  key: const ValueKey('word'),
                  style: AppTypography.headline.copyWith(
                    color: AppColors.burntOrange,
                  ),
                )
              : const BrandLogo(
                  key: ValueKey('mark'),
                  variant: BrandLogoVariant.mark,
                  height: AppSizes.loaderFace,
                ),
        ),
      ),
    );
    final loader = Semantics(
      label: l10n.commonLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ScaleTransition(scale: _scale, child: face),
      ),
    );
    if (!widget.blur) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(child: loader),
      );
    }
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: ColoredBox(
          color: AppColors.white.withValues(alpha: 0.6),
          child: Center(child: loader),
        ),
      ),
    );
  }
}
