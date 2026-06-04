import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/stealth_companion_service.dart';
import '../../services/accessibility_automation_service.dart';
import '../../providers/campaign_provider.dart';
import '../theme/app_theme.dart';

/// Campaign Launch Screen — shown after the wizard is complete.
/// Displays live automation progress, jitter timers, and pause/stop controls.
class CampaignLaunchScreen extends StatefulWidget {
  const CampaignLaunchScreen({super.key});

  @override
  State<CampaignLaunchScreen> createState() => _CampaignLaunchScreenState();
}

class _CampaignLaunchScreenState extends State<CampaignLaunchScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  String? _errorMessage;
  bool _isLaunching = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _launch() async {
    final campaign = context.read<CampaignProvider>().draftCampaign;
    if (campaign == null) {
      setState(() => _errorMessage = 'No campaign configured. Go back and complete the wizard.');
      return;
    }

    setState(() {
      _isLaunching = true;
      _errorMessage = null;
    });

    final error = await AccessibilityAutomationService().startCampaign(campaign);
    if (mounted) {
      setState(() {
        _isLaunching = false;
        _errorMessage = error;
      });
    }
  }

  Future<void> _stop() async {
    await AccessibilityAutomationService().stopCampaign();
  }

  @override
  Widget build(BuildContext context) {
    final automation = context.watch<AccessibilityAutomationService>();
    final companion  = context.watch<StealthCompanionService>();
    final campaign   = automation.currentCampaign;
    final isRunning  = automation.isRunning;
    final done       = campaign?.lastMentionedIndex ?? 0;
    final total      = campaign?.totalLeads ?? 0;
    final progress   = total == 0 ? 0.0 : done / total;

    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: const Text('Campaign Launch'),
        backgroundColor: AppTheme.bgColor,
        actions: [
          if (isRunning)
            TextButton.icon(
              onPressed: _stop,
              icon: const Icon(Icons.stop_circle_rounded, color: AppTheme.errorColor),
              label: const Text('STOP', style: TextStyle(color: AppTheme.errorColor, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Companion Status Card ──────────────────────────────────────
            _CompanionStatusCard(isLinked: companion.isSessionLinked),
            const SizedBox(height: 20),

            // ── Campaign Progress Card ─────────────────────────────────────
            if (isRunning || done > 0) ...[
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isRunning
                        ? AppTheme.primaryColor.withOpacity(0.4)
                        : AppTheme.borderColor,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AnimatedBuilder(
                          animation: _pulseController,
                          builder: (_, __) => Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isRunning
                                  ? AppTheme.primaryColor
                                      .withOpacity(0.4 + _pulseController.value * 0.6)
                                  : AppTheme.mutedColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          isRunning ? 'CAMPAIGN RUNNING' : 'CAMPAIGN IDLE',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                            color: isRunning ? AppTheme.primaryColor : AppTheme.mutedColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      campaign?.name ?? 'Campaign',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textColor,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: AppTheme.borderColor,
                        valueColor: const AlwaysStoppedAnimation(AppTheme.primaryColor),
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$done mentions sent',
                          style: const TextStyle(
                            color: AppTheme.textColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '$total total',
                          style: const TextStyle(color: AppTheme.mutedColor, fontSize: 13),
                        ),
                      ],
                    ),
                    if (isRunning) ...[
                      const SizedBox(height: 20),
                      const _StatusInfoRow(
                        icon: Icons.timer_outlined,
                        label: 'Human jitter active',
                        value: '45 – 120s between batches',
                      ),
                      const SizedBox(height: 8),
                      const _StatusInfoRow(
                        icon: Icons.nights_stay_outlined,
                        label: 'Rest cycle',
                        value: '20 – 45 min after every 15 posts',
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // ── Launch Button ──────────────────────────────────────────────
            if (!isRunning && !companion.isSessionLinked) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.warningColor.withOpacity(0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: AppTheme.warningColor, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Link your WhatsApp companion (Step 5) before launching.',
                        style: TextStyle(color: AppTheme.warningColor, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (!isRunning)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLaunching || !companion.isSessionLinked ? null : _launch,
                  icon: _isLaunching
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.rocket_launch_rounded),
                  label: Text(
                    _isLaunching ? 'LAUNCHING...' : 'LAUNCH CAMPAIGN',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),

            if (isRunning)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _stop,
                  icon: const Icon(Icons.stop_circle_outlined, color: AppTheme.errorColor),
                  label: const Text(
                    'STOP CAMPAIGN',
                    style: TextStyle(
                        color: AppTheme.errorColor, fontWeight: FontWeight.bold),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.errorColor),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),

            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                style: const TextStyle(color: AppTheme.errorColor, fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ],

            const SizedBox(height: 40),

            // ── Info Footer ────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: const Column(
                children: [
                  Icon(Icons.shield_outlined, color: AppTheme.primaryColor, size: 28),
                  SizedBox(height: 8),
                  Text(
                    'Your campaign runs entirely inside Tagora via the native WhatsApp companion channel. No external servers are used. Your session data is AES-256 encrypted on your device.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.mutedColor, fontSize: 12, height: 1.6),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Companion Status Card ─────────────────────────────────────────────────
class _CompanionStatusCard extends StatelessWidget {
  final bool isLinked;
  const _CompanionStatusCard({required this.isLinked});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLinked
            ? AppTheme.primaryColor.withOpacity(0.08)
            : AppTheme.errorColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLinked
              ? AppTheme.primaryColor.withOpacity(0.3)
              : AppTheme.errorColor.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isLinked ? Icons.verified_user_rounded : Icons.link_off_rounded,
            color: isLinked ? AppTheme.primaryColor : AppTheme.errorColor,
            size: 28,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isLinked ? 'Companion Linked' : 'Companion Not Linked',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isLinked ? AppTheme.textColor : AppTheme.errorColor,
                  ),
                ),
                Text(
                  isLinked
                      ? 'WhatsApp session active. Ready to launch.'
                      : 'Go to New Campaign → Step 5 to link WhatsApp.',
                  style: const TextStyle(fontSize: 12, color: AppTheme.mutedColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _StatusInfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.mutedColor, size: 16),
        const SizedBox(width: 8),
        Text('$label: ', style: const TextStyle(color: AppTheme.mutedColor, fontSize: 12)),
        Expanded(
          child: Text(value,
              style: const TextStyle(
                  color: AppTheme.textColor, fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
