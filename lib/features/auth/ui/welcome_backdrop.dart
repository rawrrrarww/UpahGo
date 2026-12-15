import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// Full-screen photos of people at work behind the welcome screen
///. A new photo fades in every 2.5 seconds; with reduced
/// motion the first photo stays. A deep-orange scrim (no black, owner's
/// colour choice) keeps the white text above it readable.
class WelcomeBackdrop extends StatefulWidget {
  const WelcomeBackdrop({super.key});

  static const photos = [
    'assets/images/welcome/welcome_1.jpg',
    'assets/images/welcome/welcome_2.jpg',
    'assets/images/welcome/welcome_3.jpg',
    'assets/images/welcome/welcome_4.jpg',
    'assets/images/welcome/welcome_5.jpg',
  ];

  static const interval = Duration(milliseconds: 2500);
  static const fade = Duration(milliseconds: 800);

  /// Fraction of the height where the orange scrim begins: just above the
  /// tagline, so the photo stays clear behind the logo.
  static const scrimStart = 0.5;

  @override
  State<WelcomeBackdrop> createState() => _WelcomeBackdropState();
}

class _WelcomeBackdropState extends State<WelcomeBackdrop> {
  Timer? _timer;
  int _index = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final photo in WelcomeBackdrop.photos) {
      precacheImage(AssetImage(photo), context);
    }
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(WelcomeBackdrop.interval, (_) {
        if (mounted) {
          setState(() => _index = (_index + 1) % WelcomeBackdrop.photos.length);
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photo = WelcomeBackdrop.photos[_index];
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: WelcomeBackdrop.fade,
          child: Image.asset(
            photo,
            key: ValueKey(photo),
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            excludeFromSemantics: true,
            gaplessPlayback: true,
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                // A light tint under the status bar only.
                AppColors.orangeText.withValues(alpha: 0.3),
                AppColors.orangeText.withValues(alpha: 0),
                AppColors.orangeText.withValues(alpha: 0),
                AppColors.orangeText.withValues(alpha: 0.8),
                AppColors.orangeText,
              ],
              stops: const [0, 0.12, WelcomeBackdrop.scrimStart, 0.64, 0.76],
            ),
          ),
        ),
      ],
    );
  }
}
