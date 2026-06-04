import 'package:flutter/material.dart';
import '../../core/database/database_helper.dart';
import '../../data/models/wallet.dart';
import '../../services/payment_service.dart';

class CreditsDashboard extends StatefulWidget {
  const CreditsDashboard({super.key});

  @override
  State<CreditsDashboard> createState() => _CreditsDashboardState();
}

class _CreditsDashboardState extends State<CreditsDashboard> {
  Wallet? _wallet;

  final List<Map<String, dynamic>> _tiers = [
    {'name': 'Free', 'price': '\$0.00', 'units': 50, 'leads': '20 leads'},
    {'name': 'Starter', 'price': '\$4.90', 'units': 2500, 'leads': '500 leads'},
    {'name': 'Growth', 'price': '\$11.90', 'units': 7500, 'leads': '1,500 leads'},
    {'name': 'Professional', 'price': '\$24.90', 'units': 30000, 'leads': '5,000 leads', 'badge': 'BEST VALUE'},
    {'name': 'Business', 'price': '\$45.90', 'units': 70000, 'leads': '12,000 leads'},
    {'name': 'Agency', 'price': '\$90.00', 'units': 150000, 'leads': '25,000 leads'},
    {'name': 'Enterprise', 'price': '\$169.00', 'units': 600000, 'leads': '100k+ leads'},
    {'name': 'PAYG', 'price': '4 NGN/unit', 'units': 0, 'leads': 'Up to 50k leads'},
  ];

  @override
  void initState() {
    super.initState();
    _loadWallet();
  }

  Future<void> _loadWallet() async {
    final wallet = await DatabaseHelper.instance.getWallet();
    setState(() {
      _wallet = wallet;
    });
  }

  void _buyTier(Map<String, dynamic> tier) async {
    // Generate a placeholder URL for Paystack/Flutterwave
    final checkoutUrl = 'https://yourdomain.com/checkout?plan=${tier['name']}';
    
    final success = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentService(
          checkoutUrl: checkoutUrl,
          planName: tier['name'],
          unitsToAdd: tier['units'] == 0 ? 1000 : tier['units'], // Handle PAYG dynamically in real app
        ),
      ),
    );

    if (success == true) {
      _loadWallet();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_wallet == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isExpired = _wallet!.isExpired;
    final displayUnits = isExpired ? 0 : _wallet!.availableUnits;

    return Scaffold(
      appBar: AppBar(title: const Text('Credits Dashboard')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: Theme.of(context).cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    Text('Current Tier: ${_wallet!.planType}', style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 16),
                    Text(
                      '$displayUnits Units',
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        color: isExpired ? Colors.red : Theme.of(context).primaryColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isExpired ? 'SUBSCRIPTION EXPIRED (Units Locked)' : 'Valid until: ${_wallet!.expiryDate.split('T').first}',
                      style: TextStyle(color: isExpired ? Colors.redAccent : Colors.grey, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text('Upgrade Plan', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            ..._tiers.map((tier) => _buildTierCard(tier)).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildTierCard(Map<String, dynamic> tier) {
    final bool isBestValue = tier.containsKey('badge');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        side: isBestValue ? BorderSide(color: Theme.of(context).primaryColor, width: 2) : BorderSide.none,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        title: Row(
          children: [
            Text(tier['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            if (isBestValue) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Theme.of(context).primaryColor, borderRadius: BorderRadius.circular(12)),
                child: const Text('BEST VALUE', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ]
          ],
        ),
        subtitle: Text('${tier['units']} units • ${tier['leads']}'),
        trailing: ElevatedButton(
          onPressed: () => _buyTier(tier),
          child: Text(tier['price']),
        ),
      ),
    );
  }
}
