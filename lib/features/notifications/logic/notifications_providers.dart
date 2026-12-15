import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/app_router.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/logic/auth_providers.dart';
import '../data/notifications_repository.dart';
import '../data/push_repository.dart';
import 'notification_route.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  ref.watch(sessionUserIdProvider);
  return SupabaseNotificationsRepository(ref.watch(supabaseClientProvider));
});

final notificationsProvider = StreamProvider.autoDispose<List<AppNotification>>(
  (ref) => ref.watch(notificationsRepositoryProvider).watch(),
);

final unreadCountProvider = Provider.autoDispose<int>(
  (ref) =>
      ref.watch(notificationsProvider).value?.where((n) => !n.read).length ?? 0,
);

final pushRepositoryProvider = Provider<PushRepository>(
  (ref) => FirebasePushRepository(ref.watch(supabaseClientProvider)),
);

/// Keeps this phone's push token linked to whoever is signed in and opens
/// the screen a tapped push points to (PRD 7.8). Watched by the app root.
///
/// Push is extra: if Firebase is missing or a call fails, the app carries on
/// with in-app notifications only.
final pushSetupProvider = Provider<void>((ref) {
  final push = ref.watch(pushRepositoryProvider);
  final router = ref.watch(appRouterProvider);
  StreamSubscription<void>? taps;
  StreamSubscription<void>? refreshes;
  var launchChecked = false;

  void open(PushTap tap) {
    final route = notificationRoute(
      kind: tap.kind,
      jobId: tap.jobId,
      threadId: tap.threadId,
    );
    if (route != null) router.push(route);
  }

  Future<void> signedIn() async {
    try {
      taps ??= push.taps().listen(open, onError: (Object _) {});
      refreshes ??= push.tokenRefreshes().listen(null, onError: (Object _) {});
      await push.register();
      if (!launchChecked) {
        launchChecked = true;
        final tap = await push.launchTap();
        if (tap != null) open(tap);
      }
    } on Object {
      // No Firebase, permission refused, or offline: in-app only.
    }
  }

  ref.listen(currentUserProvider, (previous, next) {
    final wasIn = previous?.value != null;
    final isIn = next.value != null;
    if (isIn && !wasIn) {
      signedIn();
    } else if (!isIn && wasIn) {
      refreshes?.cancel();
      refreshes = null;
    }
  }, fireImmediately: true);

  ref.onDispose(() {
    taps?.cancel();
    refreshes?.cancel();
  });
});
