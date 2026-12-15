import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/offline/offline_store.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/logic/auth_providers.dart';
import '../data/job_feed_repository.dart';
import 'job_listing.dart';

final jobFeedRepositoryProvider = Provider<JobFeedRepository>((ref) {
  // Another account sees other jobs (its own are left out of the feed).
  ref.watch(sessionUserIdProvider);
  return SupabaseJobFeedRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(offlineStoreProvider),
  );
});

class JobFilterNotifier extends Notifier<JobFilter> {
  /// Every open job by default, near or far; a radius is opt-in.
  @override
  JobFilter build() => const JobFilter(anyDistance: true);

  void set(JobFilter filter) => state = filter;
}

final jobFilterProvider = NotifierProvider<JobFilterNotifier, JobFilter>(
  JobFilterNotifier.new,
);

final jobFeedProvider = FutureProvider.autoDispose<List<JobListing>>(
  (ref) =>
      ref.watch(jobFeedRepositoryProvider).feed(ref.watch(jobFilterProvider)),
);

final jobDetailProvider = FutureProvider.autoDispose
    .family<JobListing?, String>(
      (ref, id) => ref.watch(jobFeedRepositoryProvider).job(id),
    );

final maxDistanceProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.watch(jobFeedRepositoryProvider).maxDistanceKm(),
);
