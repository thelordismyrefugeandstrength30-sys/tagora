import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/campaign_provider.dart';
import '../wizard_widgets.dart';
import '../../theme/app_theme.dart';

class Step4Processor extends StatefulWidget {
  final VoidCallback onNext;
  const Step4Processor({super.key, required this.onNext});

  @override
  State<Step4Processor> createState() => _Step4ProcessorState();
}

class _Step4ProcessorState extends State<Step4Processor> {
  bool _isDone = false;

  Future<void> _start() async {
    await context.read<CampaignProvider>().processLeads();
    if (mounted) setState(() => _isDone = true);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CampaignProvider>();
    final isProcessing = provider.isProcessing;

    return WizardStepScaffold(
      icon: Icons.memory_rounded,
      title: 'Stream Injection',
      subtitle: 'Tagora is now ingesting and normalizing your lead database.',
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              children: [
                LinearProgressIndicator(
                  value: provider.processingProgress,
                  backgroundColor: AppTheme.borderColor,
                  valueColor: const AlwaysStoppedAnimation(AppTheme.primaryColor),
                  minHeight: 8,
                ),
                const SizedBox(height: 16),
                Text(provider.processingStatus,
                    style: const TextStyle(fontSize: 12, color: AppTheme.mutedColor, fontFamily: 'monospace')),
              ],
            ),
          ),
          const SizedBox(height: 32),
          if (!_isDone && !isProcessing)
            WizardNextButton(onTap: _start, label: 'START SYSTEM INJECTION')
          else if (_isDone)
            WizardNextButton(onTap: widget.onNext, label: 'CONTINUE')
          else
            const WizardNextButton(label: 'PROCESSING...'),
        ],
      ),
    );
  }
}
