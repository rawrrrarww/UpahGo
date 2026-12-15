import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/logic/auth_providers.dart';
import '../data/invitations_repository.dart';

final invitationsRepositoryProvider = Provider<InvitationsRepository>((ref) {
  ref.watch(sessionUserIdProvider);
  return SupabaseInvitationsRepository(ref.watch(supabaseClientProvider));
});

final myInvitationsProvider = FutureProvider.autoDispose<List<Invitation>>(
  (ref) => ref.watch(invitationsRepositoryProvider).mine(),
);

final jobInvitationsProvider = FutureProvider.autoDispose
    .family<List<Invitation>, String>(
      (ref, jobId) => ref.watch(invitationsRepositoryProvider).forJob(jobId),
    );

final autoFindOnProvider = FutureProvider.autoDispose.family<bool, String>(
  (ref, jobId) => ref.watch(invitationsRepositoryProvider).autoFindOn(jobId),
);

final suggestedWorkersProvider = FutureProvider.autoDispose
    .family<List<SuggestedWorker>, String>(
      (ref, jobId) =>
          ref.watch(invitationsRepositoryProvider).suggestWorkers(jobId),
    );

final acceptsInvitationsProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(invitationsRepositoryProvider).acceptsInvitations(),
);
