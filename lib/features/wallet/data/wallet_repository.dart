import 'package:supabase_flutter/supabase_flutter.dart';

import '../../applications/data/applications_repository.dart';
import '../logic/wallet_models.dart';

/// Saldo UpahGo (PRD 7.5). Balances change only inside the database
/// functions; the app reads and asks for withdrawals.
abstract class WalletRepository {
  Future<int> balance();
  Future<List<WalletEntry>> history();

  /// Simulated in Phase 1. The name must match the KTP name (BR-12).
  Future<void> requestPayout({
    required int amount,
    required PayoutDestination destination,
    required String name,
    required String accountNumber,
  });

  /// KTP name, to prefill the account holder field.
  Future<String> myName();
}

class SupabaseWalletRepository implements WalletRepository {
  SupabaseWalletRepository(this._client);

  final SupabaseClient _client;

  String get _userId => _client.auth.currentUser!.id;

  @override
  Future<int> balance() async {
    final row = await _client
        .from('wallets')
        .select('balance')
        .eq('user_id', _userId)
        .maybeSingle();
    return (row?['balance'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<List<WalletEntry>> history() async {
    final rows = await _client
        .from('wallet_ledger')
        .select('entry_type, amount, created_at, jobs(title)')
        .eq('wallet_user_id', _userId)
        .order('created_at', ascending: false)
        .limit(100);
    // Employers also see the wages they paid by QRIS (PRD 7.5: history for
    // both sides). Only jobs I posted: RLS also lets an accepted worker read
    // the payment of the job, which is not money that left their wallet.
    final paid = await _client
        .from('payments')
        .select('total_amount, paid_at, jobs!inner(title, poster_id)')
        .eq('status', 'paid')
        .eq('jobs.poster_id', _userId)
        .order('paid_at', ascending: false)
        .limit(100);
    return [
      ...rows.map(WalletEntry.fromRow),
      for (final p in paid)
        WalletEntry(
          type: 'payment',
          amount: -(p['total_amount'] as num).toInt(),
          createdAt: DateTime.parse(p['paid_at'] as String).toLocal(),
          jobTitle: (p['jobs'] as Map?)?['title'] as String?,
        ),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> requestPayout({
    required int amount,
    required PayoutDestination destination,
    required String name,
    required String accountNumber,
  }) async {
    try {
      await _client.rpc<String>(
        'request_payout',
        params: {
          'p_amount': amount,
          'p_destination_type': destination.name,
          'p_destination_name': name.trim(),
          'p_destination_account_masked': maskAccount(accountNumber),
        },
      );
    } on PostgrestException catch (e) {
      throw ActionException(e.message);
    }
  }

  @override
  Future<String> myName() async {
    final row = await _client
        .from('profiles')
        .select('full_name')
        .eq('id', _userId)
        .single();
    return row['full_name'] as String? ?? '';
  }
}
