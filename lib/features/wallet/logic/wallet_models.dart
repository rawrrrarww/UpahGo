/// One line of `wallet_ledger`. Credit > 0, debit < 0 (whole Rupiah).
class WalletEntry {
  const WalletEntry({
    required this.type,
    required this.amount,
    required this.createdAt,
    this.jobTitle,
  });

  factory WalletEntry.fromRow(Map<String, dynamic> row) => WalletEntry(
    type: row['entry_type'] as String,
    amount: (row['amount'] as num).toInt(),
    createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    jobTitle: (row['jobs'] as Map?)?['title'] as String?,
  );

  /// wage_release, refund, payout, payout_reversal; 'payment' for a QRIS
  /// the employer paid (not a wallet movement).
  final String type;
  final int amount;
  final DateTime createdAt;
  final String? jobTitle;
}

enum PayoutDestination { bank, ewallet }

/// Minimum withdrawal, same as the `payouts.amount` check.
const minPayout = 50000;

/// "••••1234": UpahGo never stores full account numbers (PRD Bab 10).
String maskAccount(String number) {
  final digits = number.replaceAll(RegExp(r'\D'), '');
  final tail = digits.length <= 4
      ? digits
      : digits.substring(digits.length - 4);
  return '••••$tail';
}
