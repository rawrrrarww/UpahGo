import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../data/poster_repository.dart';

final posterRepositoryProvider = Provider<PosterRepository>(
  (ref) => SupabasePosterRepository(ref.watch(supabaseClientProvider)),
);

final posterSummaryProvider = FutureProvider.autoDispose
    .family<PosterSummary?, String>(
      (ref, userId) => ref.watch(posterRepositoryProvider).summary(userId),
    );
