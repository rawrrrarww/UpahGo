import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../l10n/app_localizations.dart';
import '../logic/pay_navigation.dart';

/// The Midtrans Snap page inside the app, so the employer never leaves
/// UpahGo. E-wallet links open their own app. The page watches the payment
/// and closes by itself once it is paid, so the employer lands straight on
/// "Pembayaran berhasil" without closing anything.
class PayWebScreen extends ConsumerStatefulWidget {
  const PayWebScreen({super.key, required this.url, required this.isPaid});

  final Uri url;

  /// Asks the server whether the payment went through.
  final Future<bool> Function() isPaid;

  @override
  ConsumerState<PayWebScreen> createState() => _PayWebScreenState();
}

class _PayWebScreenState extends ConsumerState<PayWebScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  Timer? _poll;
  bool _checking = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => _check());
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          // Snap moves to its result page (#/success, #/pending) after
          // the simulator or the bank confirms: ask at once.
          onUrlChange: (_) => _check(),
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null || payNavigationFor(uri) == PayNavigation.stay) {
              return NavigationDecision.navigate;
            }
            _openOutside(uri);
            return NavigationDecision.prevent;
          },
        ),
      )
      ..loadRequest(widget.url);
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    if (_checking || _done) return;
    _checking = true;
    try {
      if (await widget.isPaid() && mounted && !_done) {
        _done = true;
        _poll?.cancel();
        Navigator.of(context).pop();
      }
    } on Object {
      // Offline for a moment: the next tick asks again.
    } finally {
      _checking = false;
    }
  }

  Future<void> _openOutside(Uri uri) async {
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object {
      opened = false;
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).payOpenFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.payChooseMethod),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: l10n.payClosePage,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
