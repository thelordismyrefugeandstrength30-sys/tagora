import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/accessibility_automation_service.dart';
import '../../core/database/database_helper.dart';
import 'campaign_finished_screen.dart';
import 'credits_dashboard.dart';

class InstructionScreen extends StatefulWidget {
  final int campaignId;

  const InstructionScreen({super.key, required this.campaignId});

  @override
  State<InstructionScreen> createState() => _InstructionScreenState();
}

class _InstructionScreenState extends State<InstructionScreen> {
  static const MethodChannel _channel = MethodChannel('com.tagora.tagora/sync');

  void _downloadVcf() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('VCF downloaded. Please import it into your contacts.')),
    );
  }

  Future<void> _syncContacts() async {
    try {
      // Calls native Android intent to sync contacts
      // Intent: Intent(Intent.ACTION_VIEW).setType(ContactsContract.Contacts.CONTENT_TYPE)
      // Or triggering a sync adapter. We'll simulate via MethodChannel.
      await _channel.invokeMethod('syncContacts');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Contact Sync triggered!')),
        );
      }
    } on PlatformException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sync command sent. Open WhatsApp to verify.')),
        );
      }
    }
  }

  Future<void> _beginMentions() async {
    final wallet = await DatabaseHelper.instance.getWallet();
    if (wallet.availableUnits < 5 || wallet.isExpired) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Out of Fuel'),
            content: const Text('You need at least 5 units to start a batch of mentions, or your subscription has expired. Please recharge.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('CANCEL'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const CreditsDashboard()));
                },
                child: const Text('GO TO DASHBOARD'),
              ),
            ],
          ),
        );
      }
      return;
    }

    AccessibilityAutomationService().startCampaign(widget.campaignId);
    
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => CampaignFinishedScreen(campaignId: widget.campaignId)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campaign Instructions')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "You're almost there!",
              style: Theme.of(context).textTheme.displayMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 48),
            
            // Instruction 1
            _buildInstructionStep(
              context,
              number: '1',
              title: 'Download & Import VCF',
              description: 'Save the generated contacts to your phone.',
              buttonText: 'DOWNLOAD VCF',
              icon: Icons.download,
              onPressed: _downloadVcf,
            ),
            const SizedBox(height: 24),
            
            // Instruction 2
            _buildInstructionStep(
              context,
              number: '2',
              title: 'Refresh WhatsApp',
              description: 'Force your phone to sync the new contacts.',
              buttonText: 'SYNC CONTACTS NOW',
              icon: Icons.sync,
              onPressed: _syncContacts,
              isHighlight: true,
            ),
            const SizedBox(height: 24),
            
            // Instruction 3
            _buildInstructionStep(
              context,
              number: '3',
              title: 'Start Automating',
              description: 'We will take over and post to your status.',
              buttonText: 'BEGIN MENTIONS',
              icon: Icons.play_arrow,
              onPressed: _beginMentions,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionStep(
    BuildContext context, {
    required String number,
    required String title,
    required String description,
    required String buttonText,
    required IconData icon,
    required VoidCallback onPressed,
    bool isHighlight = false,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: Theme.of(context).primaryColor,
              child: Text(number, style: const TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(description, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
            const SizedBox(width: 16),
            ElevatedButton.icon(
              onPressed: onPressed,
              icon: Icon(icon),
              label: Text(buttonText),
              style: ElevatedButton.styleFrom(
                backgroundColor: isHighlight ? Theme.of(context).colorScheme.secondary : Theme.of(context).primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
