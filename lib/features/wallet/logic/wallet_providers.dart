import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/logic/auth_providers.dart';
import '../data/wallet_repository.dart';
import 'wallet_models.dart';

final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  ref.watch(sessionUserIdProvider);
  return SupabaseWalletRepository(ref.watch(supabaseClientProvider));
});

final walletBalanceProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.watch(walletRepositoryProvider).balance(),
);

final walletHistoryProvider = FutureProvider.autoDispose<List<WalletEntry>>(
  (ref) => ref.watch(walletRepositoryProvider).history(),
);
