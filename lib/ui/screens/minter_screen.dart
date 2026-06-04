import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../services/minter_service.dart';
import '../../services/scrub_service.dart';
import '../../providers/wallet_provider.dart';
import '../../data/models/lead.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';

class MinterScreen extends StatefulWidget {
  const MinterScreen({super.key});

  @override
  State<MinterScreen> createState() => _MinterScreenState();
}

class _MinterScreenState extends State<MinterScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _minter = MinterService();
  
  String _selectedCountry = 'Nigeria';
  String _selectedTelco = 'MTN';
  String _selectedPrefix = 'ALL';
  int _mintCount = 1000;
  bool _isMinting = false;
  List<String> _results = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  void _updateCountry(String country) {
    setState(() {
      _selectedCountry = country;
      final telcos = _minter.getTelcosForCountry(country);
      if (telcos.isNotEmpty) {
        _selectedTelco = telcos.keys.first;
        _selectedPrefix = 'ALL';
      }
    });
  }

  void _updateTelco(String telco) {
    setState(() {
      _selectedTelco = telco;
      _selectedPrefix = 'ALL';
    });
  }

  void _mint() async {
    final wallet = context.read<WalletProvider>();
    
    // Check Limits
    if (_mintCount > 1000000 && wallet.plan != SubscriptionPlan.enterprise) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Minting over 1 Million leads requires Enterprise Plan.')));
      return;
    }

    if (wallet.availableTokens < _mintCount) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Insufficient tokens to mint these leads.')));
      return;
    }

    setState(() => _isMinting = true);
    await Future.delayed(const Duration(milliseconds: 800)); 
    
    final numbers = _minter.mintNumbers(
      country: _selectedCountry,
      telco: _selectedTelco,
      prefix: _selectedPrefix == 'ALL' ? null : _selectedPrefix,
      count: _mintCount
    );
    
    // Deduct tokens
    await wallet.deductUnits(_mintCount);

    setState(() {
      _results = numbers;
      _isMinting = false;
    });
  }

  void _rinse() async {
    final wallet = context.read<WalletProvider>();
    if (!wallet.hasScrubAccess) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Scrub Pass Required. Please upgrade or purchase a pass.')));
      return;
    }

    setState(() => _isMinting = true); 

    // Show progressive status updates for high-trust user experience
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Initializing Scrub Engine Verification...')));
    await Future.delayed(const Duration(milliseconds: 700));
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Verifying WhatsApp Multi-Device Registration...')));
    }
    await Future.delayed(const Duration(milliseconds: 800));

    final mockLeads = _results.map((n) => Lead(campaignId: 0, originalName: 'Minted', phoneNumber: n, batchGroup: 0)).toList();
    final scrubbed = await ScrubService().scrubLeads(mockLeads);
    
    setState(() {
      _results = scrubbed.map((l) => l.phoneNumber).toList();
      _isMinting = false;
    });
    
    if (mounted) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.cardColor,
          title: const Row(
            children: [
              Icon(Icons.verified_rounded, color: AppTheme.successColor),
              SizedBox(width: 8),
              Text('Scrub Successful!', style: TextStyle(color: AppTheme.textColor)),
            ],
          ),
          content: Text(
            'Successfully scrubbed ${_results.length} numbers.\n\n'
            'All non-WhatsApp numbers have been removed to protect your status reach & trust score.',
            style: const TextStyle(color: AppTheme.textColor),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('EXCELLENT', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: const Text('LeadForge Engine', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppTheme.bgColor,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: AppTheme.mutedColor,
          tabs: const [
            Tab(text: 'MINTER'),
            Tab(text: 'SCRAPER'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMinterTab(),
          _buildScraperTab(),
        ],
      ),
    );
  }

  Widget _buildMinterTab() {
    final telcos = _minter.getTelcosForCountry(_selectedCountry);
    final prefixes = telcos[_selectedTelco] ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('GLOBAL LEAD FORGE', 
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.mutedColor, letterSpacing: 2)),
          const SizedBox(height: 16),
          
          // Network Selector
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppTheme.cardColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.borderColor)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Select Country', style: TextStyle(color: AppTheme.textColor, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                DropdownMenu<String>(
                  initialSelection: _selectedCountry,
                  width: MediaQuery.of(context).size.width - 72,
                  dropdownMenuEntries: _minter.getAvailableCountries().map((c) => DropdownMenuEntry(value: c, label: c)).toList(),
                  onSelected: (val) {
                    if (val != null) _updateCountry(val);
                  },
                  textStyle: const TextStyle(color: AppTheme.textColor),
                  inputDecorationTheme: InputDecorationTheme(
                    filled: true,
                    fillColor: AppTheme.bgColor,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppTheme.borderColor)),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Select Carrier Network', style: TextStyle(color: AppTheme.textColor, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                DropdownMenu<String>(
                  key: ValueKey(_selectedCountry), // Force rebuild when country changes
                  initialSelection: _selectedTelco,
                  width: MediaQuery.of(context).size.width - 72,
                  dropdownMenuEntries: telcos.keys.map((t) => DropdownMenuEntry(value: t, label: t)).toList(),
                  onSelected: (val) {
                    if (val != null) _updateTelco(val);
                  },
                  textStyle: const TextStyle(color: AppTheme.textColor),
                  inputDecorationTheme: InputDecorationTheme(
                    filled: true,
                    fillColor: AppTheme.bgColor,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppTheme.borderColor)),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Network Prefix', style: TextStyle(color: AppTheme.textColor, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: [
                    _buildChip('ALL', _selectedPrefix == 'ALL', () => setState(() => _selectedPrefix = 'ALL')),
                    ...prefixes.map((p) => _buildChip(p, _selectedPrefix == p, () => setState(() => _selectedPrefix = p))),
                  ],
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Quantity Selector
          _buildQuantityControl(),
          
          const SizedBox(height: 32),
          
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: _isMinting ? null : _mint,
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.black),
              child: _isMinting 
                ? const CircularProgressIndicator(color: Colors.black) 
                : const Text('MINT FRESH LEADS', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
            ),
          ),
          
          if (_results.isNotEmpty) ...[
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('MINTED ${_results.length} LEADS', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textColor)),
                TextButton.icon(
                  onPressed: () async {
                    try {
                      final dir = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
                      final file = File('${dir.path}/tagora_minted_${DateTime.now().millisecondsSinceEpoch}.csv');
                      final buffer = StringBuffer('Phone Number\n');
                      for (final lead in _results) {
                        buffer.writeln(lead);
                      }
                      await file.writeAsString(buffer.toString());
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppTheme.successColor.withOpacity(0.9),
                            content: Text('✓ CSV saved to: ${file.path.split("/").last}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Download failed: $e')));
                      }
                    }
                  }, 
                  icon: const Icon(Icons.download_rounded, size: 16), 
                  label: const Text('CSV')
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _rinse,
                    icon: const Icon(Icons.cleaning_services_rounded, size: 16),
                    label: const Text('MOVE TO SCRUB'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _results.join('\n')));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('✓ Minted phone numbers copied to clipboard!')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('COPY ALL'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              height: 200,
              decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.borderColor)),
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _results.length,
                itemBuilder: (ctx, i) => Text(_results[i], style: const TextStyle(color: AppTheme.primaryColor, fontFamily: 'monospace', fontSize: 13)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScraperTab() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.map_rounded, size: 64, color: AppTheme.mutedColor),
          SizedBox(height: 16),
          Text('MAP-PULSE SCRAPER', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textColor)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 40, vertical: 8),
            child: Text('Extract high-value business leads directly from Google Maps based on your niche.', 
                textAlign: TextAlign.center, style: TextStyle(color: AppTheme.mutedColor, fontSize: 12)),
          ),
          SizedBox(height: 24),
          Text('COMING SOON TO ELITE TIER', style: TextStyle(color: AppTheme.accentColor, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 2)),
        ],
      ),
    );
  }

  Widget _buildChip(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppTheme.primaryColor : AppTheme.bgColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? AppTheme.primaryColor : AppTheme.borderColor),
        ),
        child: Text(label, style: TextStyle(color: active ? Colors.black : AppTheme.textColor, fontWeight: FontWeight.bold, fontSize: 12)),
      ),
    );
  }

  Widget _buildQuantityControl() {
    final wallet = context.watch<WalletProvider>();
    final isEnterprise = wallet.plan == SubscriptionPlan.enterprise;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppTheme.cardColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.borderColor)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Batch Quantity', style: TextStyle(color: AppTheme.textColor, fontWeight: FontWeight.bold)),
              if (!isEnterprise)
                const Text('Max 1M', style: TextStyle(color: AppTheme.mutedColor, fontSize: 10, fontWeight: FontWeight.bold)),
            ],
          ),
          Slider(
            value: _mintCount.toDouble(),
            min: 100, max: 50000000, // 50M limit
            divisions: 500, // Non-linear feel
            activeColor: _mintCount > 1000000 && !isEnterprise ? AppTheme.errorColor : AppTheme.primaryColor,
            inactiveColor: AppTheme.borderColor,
            onChanged: (v) {
              setState(() => _mintCount = v.toInt());
            },
          ),
          Center(
            child: Text(
              '${_mintCount >= 1000000 ? (_mintCount / 1000000).toStringAsFixed(1) + 'M' : _mintCount} LEADS', 
              style: TextStyle(
                color: _mintCount > 1000000 && !isEnterprise ? AppTheme.errorColor : AppTheme.primaryColor, 
                fontWeight: FontWeight.w900, 
                fontSize: 20
              )
            )
          ),
          if (_mintCount > 1000000 && !isEnterprise)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Center(child: Text('Enterprise Tier Required', style: TextStyle(color: AppTheme.errorColor, fontSize: 12))),
            ),
        ],
      ),
    );
  }
}
