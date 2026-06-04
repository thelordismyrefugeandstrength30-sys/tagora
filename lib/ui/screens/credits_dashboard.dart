import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/wallet_provider.dart';
import '../../services/payment_service.dart';
import '../theme/app_theme.dart';

class CreditsDashboard extends StatelessWidget {
  const CreditsDashboard({super.key});

  final List<Map<String, dynamic>> _tiers = const [
    {'name': 'Starter', 'price': '\$5.00', 'amountCent': 500, 'tokens': 2000, 'leads': '500 leads/list', 'color': AppTheme.primaryColor},
    {'name': 'Growth', 'price': '\$15.00', 'amountCent': 1500, 'tokens': 10000, 'leads': '2,000 leads/list', 'badge': 'RECOMMENDED', 'color': Color(0xFF3B82F6)},
    {'name': 'Professional', 'price': '\$49.00', 'amountCent': 4900, 'tokens': 50000, 'leads': '10,000 leads/list', 'color': AppTheme.accentColor},
    {'name': 'Elite', 'price': '\$99.00', 'amountCent': 9900, 'tokens': 250000, 'leads': '50,000 leads/list', 'color': Colors.amber},
    {'name': 'Enterprise', 'price': 'Contact Us', 'tokens': 1000000, 'leads': 'Unlimited Capacity', 'color': AppTheme.textColor},
  ];

  void _buyTier(BuildContext context, Map<String, dynamic> tier) async {
    if (tier['name'] == 'Enterprise') {
      final url = Uri.parse("https://wa.me/YOUR_ENTERPRISE_NUMBER?text=Hello, I'm interested in the Enterprise Plan.");
      if (await canLaunchUrl(url)) {
        await launchUrl(url);
      }
      return;
    }

    final checkoutUrl = 'https://tagora.flow/checkout?plan=${tier['name'].toString().toLowerCase()}';
    
    final success = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaystackCheckout(
          checkoutUrl: checkoutUrl,
          planName: tier['name'],
          purchasedTokens: tier['tokens'],
          amountCent: tier['amountCent'],
        ),
      ),
    );

    if (success == true && context.mounted) {
      context.read<WalletProvider>().load();
    }
  }

  void _showSecretKeyDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        title: const Text('Admin God Mode'),
        content: TextField(
          controller: controller,
          obscureText: true,
          style: const TextStyle(color: AppTheme.textColor),
          decoration: const InputDecoration(hintText: 'Enter Secret Key'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          ElevatedButton(
            onPressed: () async {
              final ok = await context.read<WalletProvider>().applyGodMode(controller.text);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(ok ? 'GOD MODE ACTIVATED ⚡' : 'Invalid Secret Key')),
                );
              }
            },
            child: const Text('ACTIVATE'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();
    final tokens = wallet.tokens;
    final isExpired = wallet.isExpired;

    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: const Text('Credits Dashboard'),
        backgroundColor: AppTheme.bgColor,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: GestureDetector(
                onLongPress: () => _showSecretKeyDialog(context),
                child: Hero(
                  tag: 'logo',
                   child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset('assets/images/logo.png', height: 80),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            
            // Current Wallet Status
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isExpired ? AppTheme.errorColor : AppTheme.borderColor),
              ),
              child: Column(
                children: [
                  Text('CURRENT BALANCE', style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  Text(
                    '${isExpired ? 0 : tokens} Tokens',
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: isExpired ? AppTheme.errorColor : AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: isExpired ? AppTheme.errorColor.withOpacity(0.1) : AppTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isExpired ? 'SUBSCRIPTION EXPIRED' : 'ACTIVE PLAN: ${wallet.planType.toUpperCase()}',
                      style: TextStyle(
                        fontSize: 12, 
                        fontWeight: FontWeight.bold, 
                        color: isExpired ? AppTheme.errorColor : AppTheme.primaryColor
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 40),
            Text('Upgrade Your Reach', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            const Text(
              'Prices in USD. Transactions processed in NGN at current bank rates.',
              style: TextStyle(fontSize: 10, color: AppTheme.mutedColor, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 24),
            
            ..._tiers.map((tier) => _buildTierCard(context, tier)),
            
            const SizedBox(height: 40),
            Text('Advanced Utilities', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            
            // Standalone Scrub Pass
            _buildUtilityCard(
              context,
              title: 'Scrub Pass',
              subtitle: 'Lead validation & Trust Score protection.',
              price: '\$10.00',
              icon: Icons.cleaning_services_rounded,
              onTap: () => _buyUtility(context, 'Scrub Pass', 1000, isScrubPass: true),
            ),
          ],
        ),
      ),
    );
  }

  void _buyUtility(BuildContext context, String name, int amountCent, {bool isScrubPass = false}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaystackCheckout(
          checkoutUrl: 'https://tagora.flow/utility',
          planName: name,
          purchasedTokens: 0,
          amountCent: amountCent,
        ),
      ),
    );
  }

  Widget _buildUtilityCard(BuildContext context, {required String title, required String subtitle, required String price, required IconData icon, required VoidCallback onTap}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 32),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textColor)),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: onTap,
            child: Text(price),
          ),
        ],
      ),
    );
  }

  Widget _buildTierCard(BuildContext context, Map<String, dynamic> tier) {
    final bool isBestValue = tier.containsKey('badge');
    final Color tierColor = tier['color'] as Color;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isBestValue ? AppTheme.accentColor : AppTheme.borderColor,
          width: isBestValue ? 2 : 1,
        ),
      ),
      child: Stack(
        children: [
          if (isBestValue)
            Positioned(
              top: 0, right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: const BoxDecoration(
                  color: AppTheme.accentColor,
                  borderRadius: BorderRadius.only(bottomLeft: Radius.circular(16), topRight: Radius.circular(14)),
                ),
                child: Text(tier['badge'], style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 12, height: 48,
                  decoration: BoxDecoration(color: tierColor, borderRadius: BorderRadius.circular(4)),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tier['name'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textColor)),
                      Text('${tier['tokens']} tokens • ${tier['leads']}', style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => _buyTier(context, tier),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tierColor,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  child: Text(tier['price']),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
