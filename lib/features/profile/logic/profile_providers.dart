import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/offline/offline_store.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/logic/auth_providers.dart';
import '../data/profile_repository.dart';
import 'profile_stats.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  ref.watch(sessionUserIdProvider);
  return SupabaseProfileRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(offlineStoreProvider),
  );
});

final myProfileStatsProvider = FutureProvider.autoDispose<ProfileStats>(
  (ref) => ref.watch(profileRepositoryProvider).myStats(),
);

final myDataProvider = FutureProvider.autoDispose<MyData>(
  (ref) => ref.watch(profileRepositoryProvider).myData(),
);
