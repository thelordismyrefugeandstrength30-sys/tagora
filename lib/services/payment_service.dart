import 'package:flutter/material.dart';
import 'package:flutter_paystack_max/flutter_paystack_max.dart' as paystack;
import 'package:provider/provider.dart';
import '../providers/wallet_provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Tagora Native Checkout Engine
class PaystackCheckout extends StatefulWidget {
  final String checkoutUrl;
  final String planName;
  final int purchasedTokens;
  final int amountCent;

  const PaystackCheckout({
    super.key,
    required this.checkoutUrl,
    required this.planName,
    required this.purchasedTokens,
    required this.amountCent,
  });

  @override
  State<PaystackCheckout> createState() => _PaystackCheckoutState();
}

class _PaystackCheckoutState extends State<PaystackCheckout> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startCheckout();
    });
  }

  Future<void> _startCheckout() async {
    final secretKey = dotenv.env['PAYSTACK_SECRET_KEY'] ?? '';
    
    if (secretKey.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Configuration Error: Secret Key missing.')),
        );
        Navigator.pop(context, false);
      }
      return;
    }

    final request = paystack.PaystackTransactionRequest(
      reference: 'TAGORA_${DateTime.now().millisecondsSinceEpoch}',
      secretKey: secretKey,
      email: 'customer@tagora.com',
      amount: widget.amountCent.toDouble(), 
      currency: paystack.PaystackCurrency.ngn, // Force NGN to match Paystack base for most West African accounts
      channel: [
        paystack.PaystackPaymentChannel.card,
        paystack.PaystackPaymentChannel.bankTransfer,
        paystack.PaystackPaymentChannel.ussd,
        paystack.PaystackPaymentChannel.mobileMoney,
      ],
    );

    try {
      // 1. Initialize the transaction
      final initialized = await paystack.PaymentService.initializeTransaction(request);

      if (initialized.status) {
        // 2. Show the payment modal and wait for user completion
        await paystack.PaymentService.showPaymentModal(
          context,
          transaction: initialized,
          callbackUrl: 'https://standard.paystack.co/close', 
        );

        // ─── SaaS SECURITY: Strict Verification Gate ───────────────────────
        // 3. Double-verify with Paystack Server (Server-to-Server)
        final verified = await paystack.PaymentService.verifyTransaction(
          initialized.data?.reference ?? request.reference,
          paystackSecretKey: secretKey,
        );

        if (verified.status == true && verified.data?.status == 'success' && mounted) {
            await context.read<WalletProvider>().applyPurchase(widget.purchasedTokens, newPlanName: widget.planName);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Verification Success: ${widget.purchasedTokens} units added.')),
            );
            Navigator.pop(context, true);
        } else {
          _handleFailure('Financial Verification Failed: Transaction was not successful.');
        }
        // ──────────────────────────────────────────────────────────────────
      } else {
        _handleFailure(initialized.message);
      }
    } catch (e) {
      _handleFailure(e.toString());
    }
  }

  void _handleFailure(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment Error: $msg')),
      );
      Navigator.pop(context, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Color(0xFF00FF88)),
            const SizedBox(height: 24),
            const Text(
              'SECURE CHECKOUT INITIALIZING...',
              style: TextStyle(
                color: Colors.white, 
                fontSize: 12, 
                letterSpacing: 2,
                fontWeight: FontWeight.bold
              ),
            ),
          ],
        ),
      ),
    );
  }
}
