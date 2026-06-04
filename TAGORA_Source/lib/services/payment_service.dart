import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../core/database/database_helper.dart';
import '../data/models/wallet.dart';

class PaymentService extends StatefulWidget {
  final String checkoutUrl;
  final String planName;
  final int unitsToAdd;

  const PaymentService({
    super.key,
    required this.checkoutUrl,
    required this.planName,
    required this.unitsToAdd,
  });

  @override
  State<PaymentService> createState() => _PaymentServiceState();
}

class _PaymentServiceState extends State<PaymentService> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            _checkWebhook(url);
          },
          onUrlChange: (UrlChange change) {
            if (change.url != null) {
              _checkWebhook(change.url!);
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  void _checkWebhook(String url) async {
    // Webhook Listener: Checks if URL indicates a successful payment
    if (url.toLowerCase().contains('success') || url.toLowerCase().contains('verified')) {
      await _injectCredits();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment Successful! ${widget.unitsToAdd} units added.')),
        );
        Navigator.pop(context, true); // Return success
      }
    } else if (url.toLowerCase().contains('cancel') || url.toLowerCase().contains('failed')) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment cancelled or failed.')),
        );
        Navigator.pop(context, false);
      }
    }
  }

  Future<void> _injectCredits() async {
    final wallet = await DatabaseHelper.instance.getWallet();
    
    // Rollover Logic: If not expired, keep old units. If expired, old units are locked/reset.
    int newUnits = widget.unitsToAdd;
    if (!wallet.isExpired) {
      newUnits += wallet.availableUnits;
    }

    // Extend expiry by 30 days
    final newExpiry = DateTime.now().add(const Duration(days: 30));

    final updatedWallet = Wallet(
      id: wallet.id,
      availableUnits: newUnits,
      planType: widget.planName,
      expiryDate: newExpiry.toIso8601String(),
      isLocked: 0,
    );

    await DatabaseHelper.instance.updateWallet(updatedWallet);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context, false),
        ),
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
