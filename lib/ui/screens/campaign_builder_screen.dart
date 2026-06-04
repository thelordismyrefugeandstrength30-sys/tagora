import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/campaign_provider.dart';
import '../theme/app_theme.dart';
import '../wizard/steps/step1_name.dart';
import '../wizard/steps/step3_upload.dart';
import '../wizard/steps/step6_media.dart';
import 'campaign_launch_screen.dart';

class CampaignBuilderScreen extends StatefulWidget {
  const CampaignBuilderScreen({super.key});

  @override
  State<CampaignBuilderScreen> createState() => _CampaignBuilderScreenState();
}

class _CampaignBuilderScreenState extends State<CampaignBuilderScreen> {
  bool _identityDone = false;
  bool _audienceDone = false;
  bool _payloadDone = false;

  void _checkStatus() {
    final draft = context.read<CampaignProvider>().draftCampaign;
    if (draft == null) return;
    setState(() {
      _identityDone = draft.name.isNotEmpty;
      _audienceDone = draft.totalLeads > 0;
      _payloadDone = draft.mediaPath != null && draft.mediaPath!.isNotEmpty;
    });
  }

  void _openModule(Widget child) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, top: 24, left: 16, right: 16),
        child: SizedBox(height: MediaQuery.of(context).size.height * 0.75, child: child),
      ),
    );
    _checkStatus();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CampaignProvider>().startNewDraft();
      _checkStatus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final canLaunch = _identityDone && _audienceDone;

    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: const Text('Campaign Builder', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppTheme.bgColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppTheme.textColor),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text('Configure Payload', style: TextStyle(color: AppTheme.mutedColor, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1)),
                  const SizedBox(height: 16),
                  
                  _BuilderCard(
                    title: 'Campaign Identity',
                    subtitle: _identityDone ? 'Configured' : 'Set name and tags',
                    icon: Icons.badge_outlined,
                    isDone: _identityDone,
                    onTap: () => _openModule(Step1Name(onNext: () => Navigator.pop(context))),
                  ),
                  const SizedBox(height: 12),
                  
                  _BuilderCard(
                    title: 'Audience Injection',
                    subtitle: _audienceDone ? 'Contacts loaded' : 'Upload CSV or Paste',
                    icon: Icons.people_outline,
                    isDone: _audienceDone,
                    onTap: () => _openModule(Step3Upload(onNext: () => Navigator.pop(context))),
                  ),
                  const SizedBox(height: 12),
                  
                  _BuilderCard(
                    title: 'Payload / Media',
                    subtitle: _payloadDone ? 'Media attached' : 'Configure WhatsApp payload',
                    icon: Icons.perm_media_outlined,
                    isDone: _payloadDone,
                    onTap: () => _openModule(Step6Media(onFinish: () => Navigator.pop(context))),
                  ),
                  const SizedBox(height: 12),
                  
                  _BuilderCard(
                    title: 'Automation Settings',
                    subtitle: 'Default Jitter Active',
                    icon: Icons.tune_rounded,
                    isDone: true, // Always true for MVP
                    onTap: () {},
                  ),
                ],
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  onPressed: canLaunch ? () {
                    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const CampaignLaunchScreen()));
                  } : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    disabledBackgroundColor: AppTheme.cardColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(
                    'INITIATE LAUNCH',
                    style: TextStyle(
                      color: canLaunch ? AppTheme.bgColor : AppTheme.mutedColor,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BuilderCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isDone;
  final VoidCallback onTap;

  const _BuilderCard({required this.title, required this.subtitle, required this.icon, required this.isDone, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDone ? AppTheme.primaryColor.withOpacity(0.5) : AppTheme.borderColor),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDone ? AppTheme.primaryColor.withOpacity(0.1) : AppTheme.bgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: isDone ? AppTheme.primaryColor : AppTheme.mutedColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textColor)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(color: isDone ? AppTheme.primaryColor : AppTheme.mutedColor, fontSize: 12)),
                ],
              ),
            ),
            Icon(isDone ? Icons.check_circle_rounded : Icons.chevron_right_rounded, 
                color: isDone ? AppTheme.primaryColor : AppTheme.mutedColor),
          ],
        ),
      ),
    );
  }
}
