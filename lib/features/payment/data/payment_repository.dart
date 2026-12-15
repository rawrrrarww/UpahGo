import 'package:supabase_flutter/supabase_flutter.dart';

import '../../applications/data/applications_repository.dart';

/// The job's single payment link (Midtrans Snap: QRIS, e-wallet, bank
/// transfer, card, minimarket; PRD 7.4). Created and checked by Edge
/// Functions; the app never talks to Midtrans. Named Qris from the
/// QRIS-only version.
class Qris {
  const Qris({
    required this.status,
    required this.amount,
    required this.expiresAt,
    this.payUrl,
  });

  factory Qris.fromJson(Map<String, dynamic> json) => Qris(
    status: json['status'] as String,
    amount: (json['amount'] as num).toInt(),
    expiresAt: DateTime.parse(json['expires_at'] as String).toLocal(),
    payUrl: json['pay_url'] as String?,
  );

  /// pending, paid, expired, cancelled.
  final String status;
  final int amount;
  final DateTime expiresAt;

  /// Midtrans Snap payment page (redirect_url), opened in the browser.
  final String? payUrl;
}

abstract class PaymentRepository {
  Future<Qris> qris(String jobId);

  /// Latest payment status after asking Midtrans (polling backup).
  Future<String> check(String jobId);
}

class SupabasePaymentRepository implements PaymentRepository {
  SupabasePaymentRepository(this._client);

  final SupabaseClient _client;

  Future<Map<String, dynamic>> _invoke(String name, String jobId) async {
    try {
      final res = await _client.functions
          .invoke(name, body: {'job_id': jobId})
          .timeout(const Duration(seconds: 30));
      return res.data as Map<String, dynamic>;
    } on FunctionException catch (e) {
      final details = e.details;
      throw ActionException(
        details is Map && details['error'] is String
            ? details['error'] as String
            : 'payment_failed',
      );
    } on Object {
      throw const ActionException('payment_failed');
    }
  }

  @override
  Future<Qris> qris(String jobId) async =>
      Qris.fromJson(await _invoke('create-qris', jobId));

  @override
  Future<String> check(String jobId) async =>
      (await _invoke('check-payment', jobId))['status'] as String;
}
