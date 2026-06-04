import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/campaign_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/help_dialog.dart';
import 'steps/step1_name.dart';
import 'steps/step2_marker.dart';
import 'steps/step3_upload.dart';
import 'steps/step5_vcf.dart';
import 'steps/step6_media.dart';

class WizardScreen extends StatefulWidget {
  const WizardScreen({super.key});

  @override
  State<WizardScreen> createState() => _WizardScreenState();
}

class _WizardScreenState extends State<WizardScreen> {
  int _currentStep = 0;
  final int _totalSteps = 5;

  final List<String> _stepTitles = [
    'Campaign Name',
    'Campaign Setup',
    'Upload Leads',
    'Phantom Injection',
    'Select Media',
  ];

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
    }
  }

  void _prevStep() {
    if (_currentStep > 0) setState(() => _currentStep--);
  }

  void _showHelp(BuildContext context) {
    final List<Map<String, String>> helpContent = [
      {'title': 'Campaign Name', 'content': 'Enter a unique name for your campaign. This is for your reference only and will not be seen by recipients.'},
      {'title': 'Campaign Setup', 'content': 'Marker codes are appended to contact names in the VCF file. Choose "Scheduled" to launch at a later date, or "Drip" to post in timed batches.'},
      {'title': 'Upload Leads', 'content': 'Upload your CSV or paste leads. The Global Prefix will normalize dialing codes. The database will stream and ingest them securely.'},
      {'title': 'Phantom Injection', 'content': 'This beams your contact list wirelessly straight into your virtual WhatsApp companion on the headless cloud server.'},
      {'title': 'Select Media', 'content': 'Select the image or video you want to share to your status. Tagora will clone this file to its internal vault for safety.'},
    ];

    HelpDialog.show(
      context,
      title: helpContent[_currentStep]['title']!,
      content: helpContent[_currentStep]['content']!,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CampaignProvider>();

    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        backgroundColor: AppTheme.bgColor,
        title: Column(
          children: [
            Text('Step ${_currentStep + 1} of $_totalSteps',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12)),
            Text(_stepTitles[_currentStep], style: Theme.of(context).textTheme.headlineSmall),
          ],
        ),
        leading: _currentStep > 0
            ? IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded), onPressed: _prevStep)
            : null,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline_rounded, color: AppTheme.mutedColor),
            onPressed: () => _showHelp(context),
          ),
        ],
      ),
      body: Column(
        children: [
          _StepProgressBar(current: _currentStep, total: _totalSteps),
          if (provider.isProcessing)
            _GlobalLoadingOverlay(
              status: provider.processingStatus,
              progress: provider.processingProgress,
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (child, animation) => SlideTransition(
                position: Tween<Offset>(begin: const Offset(0.08, 0), end: Offset.zero).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
                ),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: KeyedSubtree(
                key: ValueKey(_currentStep),
                child: _buildStep(context, provider),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(BuildContext context, CampaignProvider provider) {
    switch (_currentStep) {
      case 0: return Step1Name(onNext: _nextStep);
      case 1: return Step2Marker(onNext: _nextStep);
      case 2: return Step3Upload(onNext: _nextStep);
      case 3: return Step5Vcf(onNext: _nextStep);
      case 4: return Step6Media(onFinish: () async {
        final ok = await provider.finalizeCampaign();
        if (ok && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('🎉 Campaign is ready to launch!')),
          );
          setState(() => _currentStep = 0);
        } else if (!ok && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Media file missing. Please re-select.')),
          );
        }
      });
      default: return const SizedBox.shrink();
    }
  }
}

class _StepProgressBar extends StatelessWidget {
  final int current;
  final int total;
  const _StepProgressBar({required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: List.generate(total, (i) {
          final done = i < current;
          final active = i == current;
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              height: 4,
              decoration: BoxDecoration(
                color: done || active ? AppTheme.primaryColor : AppTheme.borderColor,
                borderRadius: BorderRadius.circular(2),
                boxShadow: active
                    ? [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.5), blurRadius: 6)]
                    : null,
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _GlobalLoadingOverlay extends StatelessWidget {
  final String status;
  final double progress;
  const _GlobalLoadingOverlay({required this.status, required this.progress});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor)),
              const SizedBox(width: 10),
              Expanded(child: Text(status, style: const TextStyle(fontSize: 13, color: AppTheme.textColor))),
            ],
          ),
          if (progress > 0) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: AppTheme.borderColor,
                valueColor: const AlwaysStoppedAnimation(AppTheme.primaryColor),
                minHeight: 4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
