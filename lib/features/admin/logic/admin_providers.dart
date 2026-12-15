import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../data/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => SupabaseAdminRepository(ref.watch(supabaseClientProvider)),
);

final isAdminProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(adminRepositoryProvider).isAdmin(),
);

final adminVerificationsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>(
      (ref) => ref.watch(adminRepositoryProvider).pendingVerifications(),
    );

final adminJobsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>(
      (ref) => ref.watch(adminRepositoryProvider).heldJobs(),
    );

final adminReportsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>(
      (ref) => ref.watch(adminRepositoryProvider).openReports(),
    );

final adminClaimsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>(
      (ref) => ref.watch(adminRepositoryProvider).openClaims(),
    );

final adminMetricsProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) => ref.watch(adminRepositoryProvider).metrics(),
);

final adminUsersProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>(
      (ref, query) => ref.watch(adminRepositoryProvider).users(query),
    );

final adminActivityProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>(
      (ref) => ref.watch(adminRepositoryProvider).activity(),
    );

final adminAllJobsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, (String?, String)>(
      (ref, filter) =>
          ref.watch(adminRepositoryProvider).allJobs(filter.$1, filter.$2),
    );

final adminJobDetailProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>(
      (ref, jobId) => ref.watch(adminRepositoryProvider).jobDetail(jobId),
    );

final adminThreadsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>(
      (ref) => ref.watch(adminRepositoryProvider).threads(),
    );

final adminThreadMessagesProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>(
      (ref, id) => ref.watch(adminRepositoryProvider).threadMessages(id),
    );

final adminTransactionsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>(
      (ref) => ref.watch(adminRepositoryProvider).transactions(),
    );

final adminReviewsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>(
      (ref) => ref.watch(adminRepositoryProvider).reviews(),
    );
