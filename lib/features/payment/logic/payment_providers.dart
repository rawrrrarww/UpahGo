import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/logic/auth_providers.dart';
import '../data/payment_repository.dart';
import '../ui/pay_web_screen.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  ref.watch(sessionUserIdProvider);
  return SupabasePaymentRepository(ref.watch(supabaseClientProvider));
});

/// Opens the Snap payment page inside the app. It closes by itself once
/// [isPaid] reports the payment, or when the employer closes it.
/// Overridable in tests (no WebView there).
typedef PayPageOpener = Future<void> Function(
  BuildContext context,
  Uri url,
  Future<bool> Function() isPaid,
);

final payPageOpenerProvider = Provider<PayPageOpener>(
  (ref) =>
      (context, uri, isPaid) => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => PayWebScreen(url: uri, isPaid: isPaid),
        ),
      ),
);

final qrisProvider = FutureProvider.autoDispose.family<Qris, String>(
  (ref, jobId) => ref.watch(paymentRepositoryProvider).qris(jobId),
);
