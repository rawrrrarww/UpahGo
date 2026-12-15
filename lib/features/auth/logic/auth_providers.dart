import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../notifications/logic/notifications_providers.dart';
import '../data/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(
    ref.watch(supabaseClientProvider),
    Env.googleWebClientId,
    beforeSignOut: () => ref.read(pushRepositoryProvider).unregister(),
  ),
);

/// The signed-in user, or null.
final currentUserProvider = StreamProvider<User?>(
  (ref) => ref.watch(authRepositoryProvider).userChanges(),
);

/// The signed-in user's id. Repositories that read "my" data watch it, so
/// switching accounts drops every list cached for the previous one (chats,
/// Kerjaku, saldo) instead of showing it under the new account.
final sessionUserIdProvider = Provider<String?>(
  (ref) => ref.watch(currentUserProvider.select((user) => user.value?.id)),
);
