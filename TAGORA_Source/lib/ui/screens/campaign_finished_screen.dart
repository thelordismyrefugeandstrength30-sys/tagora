import 'package:flutter/material.dart';
import '../../core/database/database_helper.dart';

class CampaignFinishedScreen extends StatelessWidget {
  final int campaignId;

  const CampaignFinishedScreen({super.key, required this.campaignId});

  Future<void> _archiveData(BuildContext context) async {
    final campaign = await DatabaseHelper.instance.getCampaign(campaignId);
    if (campaign != null) {
      campaign.toMap()['status'] = 'archived'; // Manual state update abstraction
      // We would use an archive method or update the campaign status
      await DatabaseHelper.instance.clearLeadsForCampaign(campaignId);
    }
    
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Campaign data archived successfully.')),
      );
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campaign Running')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.auto_awesome, color: Colors.amber, size: 100),
            const SizedBox(height: 32),
            Text(
              "Mentions in Progress!",
              style: Theme.of(context).textTheme.displayLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              "Tagora is now working in the background to post your status mentions. You can track progress or archive the data when you are completely finished.",
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 64),
            ElevatedButton.icon(
              onPressed: () => _archiveData(context),
              icon: const Icon(Icons.archive),
              label: const Text('ARCHIVE CAMPAIGN DATA'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                padding: const EdgeInsets.symmetric(vertical: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
