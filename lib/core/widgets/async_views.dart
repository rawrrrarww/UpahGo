import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'flow_widgets.dart';

/// Loading, error, empty, and success states for one loaded value
/// (every screen handles all four).
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({
    super.key,
    required this.value,
    required this.onRetry,
    required this.builder,
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (value) {
      AsyncData(value: final data) => builder(data),
      AsyncError() => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.gutter),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InlineMessage.error(text: l10n.commonLoadError),
              const SizedBox(height: AppSpacing.md),
              FilledButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
            ],
          ),
        ),
      ),
      _ => const QuietLoader(),
    };
  }
}

/// Icon and one sentence for an empty list.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    // Centred wherever it sits: across a list, and in the middle of an
    // otherwise empty screen.
    // A quiet line icon and grey text: an empty list is not an event.
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppSizes.emptyIcon + AppSpacing.lg,
              height: AppSizes.emptyIcon + AppSpacing.lg,
              decoration: const BoxDecoration(
                color: AppColors.paleOrange,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: AppSizes.emptyIcon * 0.6,
                color: AppColors.brandOrange,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Loading for quick loads (chat, lists, sheets): nothing at all for the
/// first half second, then a small spinner. The branded animation is kept
/// for the long waits only (sign-in and the first home load).
class QuietLoader extends StatefulWidget {
  const QuietLoader({super.key});

  /// Loads shorter than this show no indicator.
  static const delay = Duration(milliseconds: 500);

  @override
  State<QuietLoader> createState() => _QuietLoaderState();
}

class _QuietLoaderState extends State<QuietLoader> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(QuietLoader.delay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).commonLoading,
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: AnimatedOpacity(
            opacity: _visible ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: const SizedBox.square(
              dimension: AppSizes.rowIcon,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
          ),
        ),
      ),
    );
  }
}
