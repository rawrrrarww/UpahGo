import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/applications/logic/applications_providers.dart';
import '../../features/jobs/logic/poster_providers.dart';
import '../../features/verification/logic/verification_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../../l10n/app_localizations.dart';

/// Bottom navigation with four destinations.
/// Also records "last active" on open and whenever the app comes back.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  late final AppLifecycleListener _lifecycle;

  void _touch() {
    ref.read(posterRepositoryProvider).touchActive();
    // An admin may have decided on the KTP while the app was away.
    ref.read(myVerificationStatusProvider.notifier).refreshQuietly();
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _touch);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _touch();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
    final l10n = AppLocalizations.of(context);
    // A plain dot, no count, when any chat has an unread message.
    final unread = ref.watch(hasUnreadChatProvider).value ?? false;
    // The same dot on Kerjaku when someone applied to one of my jobs.
    final applied =
        ref.watch(myJobsProvider).value?.any((j) => j.hasNewApplicants) ??
        false;
    NavigationDestination destination(
      IconData icon,
      IconData selected,
      String label, {
      bool dot = false,
      String? dotLabel,
    }) => NavigationDestination(
      icon: Badge(
        smallSize: AppSizes.unreadDot,
        isLabelVisible: dot,
        child: Icon(icon),
      ),
      selectedIcon: Badge(
        smallSize: AppSizes.unreadDot,
        isLabelVisible: dot,
        child: Icon(selected),
      ),
      label: label,
      tooltip: dot ? dotLabel : null,
    );

    return Scaffold(
      body: shell,
      // A hairline on top instead of a shadow or a coloured pill.
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.hairline)),
        ),
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (index) => shell.goBranch(
            index,
            initialLocation: index == shell.currentIndex,
          ),
          destinations: [
            destination(Icons.home_outlined, Icons.home_rounded, l10n.navHome),
            destination(
              Icons.work_outline_rounded,
              Icons.work_rounded,
              l10n.navWork,
              dot: applied,
              dotLabel: l10n.workNewApplicantsDot,
            ),
            destination(
              Icons.chat_bubble_outline_rounded,
              Icons.chat_bubble_rounded,
              l10n.navChat,
              dot: unread,
              dotLabel: l10n.chatUnreadLabel,
            ),
            destination(
              Icons.person_outline_rounded,
              Icons.person_rounded,
              l10n.navProfile,
            ),
          ],
        ),
      ),
    );
  }
}
