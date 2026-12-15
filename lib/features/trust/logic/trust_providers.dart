import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/logic/auth_providers.dart';
import '../data/trust_repository.dart';
import 'trust_models.dart';

final trustRepositoryProvider = Provider<TrustRepository>((ref) {
  ref.watch(sessionUserIdProvider);
  return SupabaseTrustRepository(ref.watch(supabaseClientProvider));
});

final crewProvider = FutureProvider.autoDispose
    .family<List<CrewMember>, String>(
      (ref, jobId) => ref.watch(trustRepositoryProvider).crew(jobId),
    );

final hasReviewedProvider = FutureProvider.autoDispose
    .family<bool, (String jobId, String revieweeId)>(
      (ref, key) =>
          ref.watch(trustRepositoryProvider).hasReviewed(key.$1, key.$2),
    );

final noShowClaimProvider = FutureProvider.autoDispose
    .family<NoShowClaim?, String>(
      (ref, applicationId) =>
          ref.watch(trustRepositoryProvider).claimFor(applicationId),
    );

final reviewsOfProvider = FutureProvider.autoDispose
    .family<List<ReviewItem>, String>(
      (ref, userId) => ref.watch(trustRepositoryProvider).reviewsOf(userId),
    );

final reviewsByMeProvider = FutureProvider.autoDispose<List<ReviewItem>>(
  (ref) => ref.watch(trustRepositoryProvider).reviewsByMe(),
);
