import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/campaign_provider.dart';
import '../../../providers/wallet_provider.dart';
import '../wizard_widgets.dart';

class Step1Name extends StatefulWidget {
  final VoidCallback onNext;
  const Step1Name({super.key, required this.onNext});

  @override
  State<Step1Name> createState() => _Step1NameState();
}

class _Step1NameState extends State<Step1Name> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.text = context.read<CampaignProvider>().draftCampaign?.name ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();
    final campaignProvider = context.watch<CampaignProvider>();
    
    final activeCount = campaignProvider.allCampaigns.where((c) => c.status != 'archived').length;
    final isLimitReached = activeCount >= wallet.maxCampaigns;

    return WizardStepScaffold(
      icon: Icons.edit_note_rounded,
      title: 'Campaign Name',
      subtitle: isLimitReached 
          ? 'CAMPAIGN LIMIT REACHED'
          : 'Give your campaign a memorable name to track its progress.',
      child: Column(
        children: [
          if (isLimitReached) ...[
            const Icon(Icons.warning_amber_rounded, size: 64, color: Colors.orange),
            const SizedBox(height: 16),
            Text(
              'Your "${wallet.planType}" plan is limited to ${wallet.maxCampaigns} concurrent campaign(s).',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Please archive an existing campaign or upgrade your subscription to continue.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70),
            ),
          ] else ...[
            TextField(
              controller: _controller,
              decoration: const InputDecoration(
                labelText: 'Campaign Name',
                hintText: 'e.g. Summer Promo 2024',
              ),
              onChanged: (val) {
                context.read<CampaignProvider>().updateDraftStep1(val);
                setState(() {}); // Trigger rebuild to enable button
              },
            ),
          ],
          const SizedBox(height: 32),
          WizardNextButton(
            onTap: (!isLimitReached && _controller.text.trim().isNotEmpty) ? widget.onNext : null,
            label: isLimitReached ? 'UPGRADE REQUIRED' : 'CONTINUE',
          ),
        ],
      ),
    );
  }
}
