import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/campaign_provider.dart';
import '../../data/models/campaign.dart';
import '../../services/accessibility_automation_service.dart';
import '../../services/contact_scrub_service.dart';
import '../theme/app_theme.dart';
import '../widgets/help_dialog.dart';
import 'campaign_builder_screen.dart';

class CampaignsScreen extends StatelessWidget {
  const CampaignsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: const Text('Campaigns'),
        backgroundColor: AppTheme.bgColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline_rounded, color: AppTheme.mutedColor),
            onPressed: () => HelpDialog.show(
              context,
              title: 'Campaign Management',
              content: 'View all your campaigns here. You can start/pause running campaigns, or archive old ones to free up marker codes.',
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<CampaignProvider>().refreshCampaigns(),
          ),
        ],
      ),
      body: Consumer<CampaignProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor));
          }

          final campaigns = provider.allCampaigns;
          if (campaigns.isEmpty) {
            return _EmptyState();
          }

          // Group campaigns by status
          final active = campaigns.where((c) => c.status == 'running' || c.status == 'paused').toList();
          final ready = campaigns.where((c) => c.status == 'ready').toList();
          final drafts = campaigns.where((c) => c.status == 'draft').toList();
          final archived = campaigns.where((c) => c.status == 'complete' || c.status == 'archived').toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (active.isNotEmpty) ...[
                _SectionHeader(title: 'Active', color: AppTheme.successColor),
                ...active.map((c) => _CampaignCard(campaign: c)),
              ],
              if (ready.isNotEmpty) ...[
                _SectionHeader(title: 'Ready to Launch', color: AppTheme.primaryColor),
                ...ready.map((c) => _CampaignCard(campaign: c)),
              ],
              if (drafts.isNotEmpty) ...[
                _SectionHeader(title: 'Drafts', color: AppTheme.mutedColor),
                ...drafts.map((c) => _CampaignCard(campaign: c)),
              ],
              if (archived.isNotEmpty) ...[
                _SectionHeader(title: 'Completed / Archived', color: AppTheme.mutedColor),
                ...archived.map((c) => _CampaignCard(campaign: c)),
              ],
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const CampaignBuilderScreen()));
        },
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: AppTheme.bgColor,
        icon: const Icon(Icons.add_circle_outline_rounded),
        label: const Text('CREATE CAMPAIGN', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final Color color;
  const _SectionHeader({required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Row(
        children: [
          Container(width: 4, height: 16, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: color, fontSize: 13, letterSpacing: 0.5)),
        ],
      ),
    );
  }
}

class _CampaignCard extends StatelessWidget {
  final Campaign campaign;
  const _CampaignCard({required this.campaign});

  Color get _statusColor {
    switch (campaign.status) {
      case 'running': return AppTheme.successColor;
      case 'paused': return AppTheme.warningColor;
      case 'ready': return AppTheme.primaryColor;
      case 'complete': return const Color(0xFF8B5CF6);
      default: return AppTheme.mutedColor;
    }
  }

  IconData get _typeIcon {
    switch (campaign.campaignType) {
      case 'scheduled': return Icons.schedule_rounded;
      case 'drip': return Icons.water_drop_rounded;
      default: return Icons.broadcast_on_personal_rounded;
    }
  }

  String _calculateRemainingTime(int lastIndex, int total) {
    if (lastIndex >= total) return "Complete";
    final remaining = total - lastIndex;
    final totalSeconds = remaining * 8; // avg 8s per lead
    if (totalSeconds < 60) {
      return "$totalSeconds sec";
    } else if (totalSeconds < 3600) {
      final mins = (totalSeconds / 60).round();
      return "$mins min";
    } else {
      final hours = (totalSeconds / 3600).toStringAsFixed(1);
      return "$hours hrs";
    }
  }

  @override
  Widget build(BuildContext context) {
    final percent = campaign.completionPercent;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(_typeIcon, size: 14, color: AppTheme.mutedColor),
                    const SizedBox(width: 6),
                    Text(campaign.campaignType.toUpperCase(),
                        style: const TextStyle(fontSize: 11, color: AppTheme.mutedColor, letterSpacing: 0.5)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _statusColor.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (campaign.status == 'running') ...[
                            const _PulsingDot(color: AppTheme.successColor),
                            const SizedBox(width: 6),
                          ],
                          Text(campaign.status.toUpperCase(),
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _statusColor)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(campaign.name, style: Theme.of(context).textTheme.headlineSmall),
                Text(campaign.markerCode, style: Theme.of(context).textTheme.bodyMedium),
                if (campaign.totalLeads > 0) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${campaign.lastMentionedIndex} / ${campaign.totalLeads} leads',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12)),
                      Text('${(percent * 100).toStringAsFixed(1)}%',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _statusColor)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: percent,
                      backgroundColor: AppTheme.borderColor,
                      valueColor: AlwaysStoppedAnimation(_statusColor),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Modern metrics/analytics indicators
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.bgColor.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        const _MetricItem(
                          label: 'EST. RATE',
                          value: '8.0s',
                          icon: Icons.speed_rounded,
                        ),
                        Container(width: 1, height: 16, color: AppTheme.borderColor),
                        _MetricItem(
                          label: 'REMAINING',
                          value: _calculateRemainingTime(campaign.lastMentionedIndex, campaign.totalLeads),
                          icon: Icons.timer_outlined,
                        ),
                        Container(width: 1, height: 16, color: AppTheme.borderColor),
                        _MetricItem(
                          label: 'EST. COST',
                          value: '${campaign.totalLeads} cr',
                          icon: Icons.token_outlined,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: AppTheme.borderColor),
          _ActionRow(campaign: campaign),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final Campaign campaign;
  const _ActionRow({required this.campaign});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<CampaignProvider>();
    final canStart = campaign.status == 'ready' || campaign.status == 'paused';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          if (canStart)
            Expanded(
              child: TextButton.icon(
                onPressed: () async {
                  final error = await AccessibilityAutomationService().startCampaign(campaign.id!);
                  if (error != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
                  }
                },
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Start'),
                style: TextButton.styleFrom(foregroundColor: AppTheme.primaryColor),
              ),
            ),
          if (campaign.status == 'running')
            Expanded(
              child: TextButton.icon(
                onPressed: () => AccessibilityAutomationService().stopCampaign(),
                icon: const Icon(Icons.pause_rounded, size: 18),
                label: const Text('Pause'),
                style: TextButton.styleFrom(foregroundColor: AppTheme.warningColor),
              ),
            ),
          Expanded(
            child: TextButton.icon(
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Archive Campaign?'),
                    content: const Text('This will delete all leads and mark the campaign as archived.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      TextButton(onPressed: () => Navigator.pop(context, true),
                          child: const Text('Archive', style: TextStyle(color: AppTheme.errorColor))),
                    ],
                  ),
                );
                if (confirm == true) await provider.archiveCampaign(campaign.id!);
              },
              icon: const Icon(Icons.archive_rounded, size: 18),
              label: const Text('Archive'),
              style: TextButton.styleFrom(foregroundColor: AppTheme.mutedColor),
            ),
          ),
          if (campaign.status == 'complete')
            Expanded(
              child: TextButton.icon(
                onPressed: () => ContactScrubService.launchPurgeIntent(campaign.markerCode),
                icon: const Icon(Icons.cleaning_services_rounded, size: 18),
                label: const Text('Scrub'),
                style: TextButton.styleFrom(foregroundColor: AppTheme.accentColor),
              ),
            ),
          Expanded(
            child: TextButton.icon(
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Delete Campaign?'),
                    content: const Text('This action cannot be undone.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      TextButton(onPressed: () => Navigator.pop(context, true),
                          child: const Text('Delete', style: TextStyle(color: AppTheme.errorColor))),
                    ],
                  ),
                );
                if (confirm == true) await provider.deleteCampaign(campaign.id!);
              },
              icon: const Icon(Icons.delete_rounded, size: 18),
              label: const Text('Delete'),
              style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.campaign_outlined, size: 80, color: AppTheme.mutedColor),
          const SizedBox(height: 16),
          Text('No Campaigns Yet', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Tap the + button to create your first campaign',
              style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 10, color: AppTheme.mutedColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 8, color: AppTheme.mutedColor, fontWeight: FontWeight.bold, letterSpacing: 0.5),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 10, color: AppTheme.textColor, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color.withValues(alpha: _controller.value),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: _controller.value * 0.5),
                blurRadius: 6,
                spreadRadius: 2,
              )
            ],
          ),
        );
      },
    );
  }
}
