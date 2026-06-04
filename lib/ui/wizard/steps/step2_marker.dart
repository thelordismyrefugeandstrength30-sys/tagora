import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/campaign_provider.dart';
import '../wizard_widgets.dart';
import '../../theme/app_theme.dart';

class Step2Marker extends StatefulWidget {
  final VoidCallback onNext;
  const Step2Marker({super.key, required this.onNext});

  @override
  State<Step2Marker> createState() => _Step2MarkerState();
}

class _Step2MarkerState extends State<Step2Marker> {
  final _markerController = TextEditingController();
  String _campaignType = 'standard';

  @override
  void initState() {
    super.initState();
    final draft = context.read<CampaignProvider>().draftCampaign;
    _markerController.text = draft?.markerCode ?? '';
    _campaignType = draft?.campaignType ?? 'standard';
  }

  void _update() {
    context.read<CampaignProvider>().updateDraftStep2(
      _markerController.text,
      _campaignType,
    );
  }

  @override
  Widget build(BuildContext context) {
    return WizardStepScaffold(
      icon: Icons.tag_rounded,
      title: 'Configuration',
      subtitle: 'Define your marker code and campaign delivery method.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _markerController,
            decoration: const InputDecoration(
              labelText: 'Marker Code (Unique ID)',
              hintText: 'e.g. SUMMER24',
            ),
            onChanged: (val) {
              _update();
              setState(() {}); // Enable button reactively
            },
          ),
          const SizedBox(height: 12),
          const Text('The marker code is appended to contact names for easy searching.',
              style: TextStyle(fontSize: 12, color: AppTheme.mutedColor)),
          const SizedBox(height: 32),
          const Text('DELIVERY METHOD',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
          const SizedBox(height: 16),
          _TypeOption(
            title: 'Standard Broadcast',
            subtitle: 'Immediate mentions to all leads.',
            icon: Icons.broadcast_on_home_rounded,
            isSelected: _campaignType == 'standard',
            onTap: () { setState(() => _campaignType = 'standard'); _update(); },
          ),
          const SizedBox(height: 12),
          _TypeOption(
            title: 'Scheduled Launch',
            subtitle: 'Post at a specific future time.',
            icon: Icons.schedule_send_rounded,
            isSelected: _campaignType == 'scheduled',
            onTap: () { setState(() => _campaignType = 'scheduled'); _update(); },
          ),
          const SizedBox(height: 12),
          _TypeOption(
            title: 'Drip Feed',
            subtitle: 'Slow, interval-based mentions.',
            icon: Icons.water_drop_rounded,
            isSelected: _campaignType == 'drip',
            onTap: () { setState(() => _campaignType = 'drip'); _update(); },
          ),
          const SizedBox(height: 32),
          WizardNextButton(
            onTap: _markerController.text.trim().isNotEmpty ? widget.onNext : null,
            label: 'CONTINUE',
          ),
        ],
      ),
    );
  }
}

class _TypeOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _TypeOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor.withOpacity(0.05) : AppTheme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? AppTheme.primaryColor : AppTheme.borderColor),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? AppTheme.primaryColor : AppTheme.mutedColor),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? AppTheme.primaryColor : AppTheme.textColor)),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.mutedColor)),
                ],
              ),
            ),
            if (isSelected) const Icon(Icons.check_circle_rounded, color: AppTheme.primaryColor, size: 20),
          ],
        ),
      ),
    );
  }
}
