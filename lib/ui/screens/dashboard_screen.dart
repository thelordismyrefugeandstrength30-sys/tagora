import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/campaign_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../providers/live_feed_provider.dart';
import '../../data/models/campaign.dart';
import '../../services/accessibility_automation_service.dart';
import '../theme/app_theme.dart';
import '../widgets/help_dialog.dart';
import 'credits_dashboard.dart';
import 'minter_screen.dart';
import 'scrub_screen.dart';
import 'package:shimmer/shimmer.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      body: SafeArea(
        child: Consumer2<WalletProvider, CampaignProvider>(
          builder: (context, wallet, campaigns, _) {
            if (wallet.isLoading || campaigns.isLoading) {
              return const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor));
            }

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              slivers: [
                _buildSaaSHeader(context),
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _VelocityChartWidget(),
                      const SizedBox(height: 20),
                      _SaaSWalletCard(wallet: wallet),
                      const SizedBox(height: 20),
                      if (campaigns.activeCampaign != null) ...[
                        _LiveCampaignHub(campaign: campaigns.activeCampaign!),
                        const SizedBox(height: 20),
                      ],
                      Consumer<LiveFeedProvider>(
                        builder: (context, feed, _) => _LiveFeedWidget(feed: feed),
                      ),
                      const SizedBox(height: 20),
                      _QuickStatsRow(campaigns: campaigns),
                      const SizedBox(height: 20),
                      _LeadForgeAccessCard(),
                      const SizedBox(height: 20),
                      _StealthLinkStatusBar(),
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  SliverAppBar _buildSaaSHeader(BuildContext context) {
    return SliverAppBar(
      floating: true,
      backgroundColor: AppTheme.bgColor,
      elevation: 0,
      title: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.asset('assets/images/logo.png', height: 28),
          ),
          const SizedBox(width: 12),
          Text('TagoraFlow', style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 22)),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.help_outline_rounded, color: AppTheme.mutedColor, size: 22),
          onPressed: () => HelpDialog.show(
            context,
            title: 'SaaS Dashboard',
            content: 'Monitoring your automation velocity and credit consumption in real-time.',
          ),
        ),
        IconButton(
          icon: const Icon(Icons.notifications_none_rounded, color: AppTheme.mutedColor, size: 22),
          onPressed: () {
            showModalBottomSheet(
              context: context,
              backgroundColor: AppTheme.cardColor,
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
              builder: (ctx) => _buildNotificationsPanel(),
            );
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildNotificationsPanel() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Notifications', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textColor)),
          const SizedBox(height: 20),
          Expanded(
            child: ListView(
              children: [
                _NotificationTile(title: 'Welcome to TagoraFlow', subtitle: 'Set up your first automated campaign today.', time: 'Just now'),
                _NotificationTile(title: 'LeadForge Upgraded', subtitle: 'The Enterprise LeadForge engine now supports multi-country generation.', time: '2 hours ago'),
                _NotificationTile(title: 'Stealth Link Active', subtitle: 'Your connection to the Phantom Android Cloud is secure.', time: '1 day ago'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String time;

  const _NotificationTile({required this.title, required this.subtitle, required this.time});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(backgroundColor: AppTheme.primaryColor.withOpacity(0.1), child: const Icon(Icons.notifications, color: AppTheme.primaryColor, size: 18)),
      title: Text(title, style: const TextStyle(color: AppTheme.textColor, fontWeight: FontWeight.bold, fontSize: 14)),
      subtitle: Text(subtitle, style: const TextStyle(color: AppTheme.mutedColor, fontSize: 12)),
      trailing: Text(time, style: const TextStyle(color: AppTheme.mutedColor, fontSize: 10)),
    );
  }
}

// ─── Velocity Chart ─────────────────────────────────────────────────────────

class _VelocityChartWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      padding: const EdgeInsets.fromLTRB(10, 20, 20, 10),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 10, bottom: 10),
            child: Text('HOURLY VELOCITY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.mutedColor, letterSpacing: 1)),
          ),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: false),
                titlesData: FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: const [
                      FlSpot(0, 3), FlSpot(2, 2), FlSpot(4, 5), FlSpot(6, 3.5),
                      FlSpot(8, 4), FlSpot(10, 8), FlSpot(12, 6),
                    ],
                    isCurved: true,
                    color: AppTheme.primaryColor,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppTheme.primaryColor.withOpacity(0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── SaaS Wallet Card ───────────────────────────────────────────────────────

class _SaaSWalletCard extends StatelessWidget {
  final WalletProvider wallet;
  const _SaaSWalletCard({required this.wallet});

  @override
  Widget build(BuildContext context) {
    final tokens = wallet.tokens;
    final expired = wallet.isExpired;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('FUEL REMAINING', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.mutedColor, letterSpacing: 1)),
              const SizedBox(height: 8),
              Text(
                '${expired ? 0 : tokens}',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(color: expired ? AppTheme.errorColor : AppTheme.textColor),
              ),
            ],
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(wallet.planType.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.accentColor)),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreditsDashboard())),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                  foregroundColor: AppTheme.primaryColor,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                child: const Text('Refuel'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Live Campaign Hub ──────────────────────────────────────────────────────

class _LiveCampaignHub extends StatelessWidget {
  final Campaign campaign;
  const _LiveCampaignHub({required this.campaign});

  @override
  Widget build(BuildContext context) {
    final percent = campaign.completionPercent;
    final isRunning = campaign.status == 'running';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isRunning ? AppTheme.primaryColor.withOpacity(0.05) : AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isRunning ? AppTheme.primaryColor.withOpacity(0.4) : AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (isRunning)
                Shimmer.fromColors(
                  baseColor: AppTheme.primaryColor,
                  highlightColor: Colors.white,
                  child: const Icon(Icons.radio_button_checked_rounded, size: 14),
                )
              else
                const Icon(Icons.radio_button_checked_rounded, size: 14, color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              if (isRunning)
                Shimmer.fromColors(
                  baseColor: AppTheme.primaryColor,
                  highlightColor: Colors.white,
                  child: const Text('LIVE MONITORING', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                )
              else
                const Text('LIVE MONITORING', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.primaryColor, letterSpacing: 1)),
              const Spacer(),
              Text('${(percent * 100).toStringAsFixed(1)}%', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
            ],
          ),
          const SizedBox(height: 12),
          Text(campaign.name, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percent,
              backgroundColor: AppTheme.borderColor,
              valueColor: const AlwaysStoppedAnimation(AppTheme.primaryColor),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => AccessibilityAutomationService().stopCampaign(),
                  icon: const Icon(Icons.pause_rounded, size: 18),
                  label: const Text('PAUSE'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => AccessibilityAutomationService().startCampaign(campaign.id!),
                  icon: const Icon(Icons.speed_rounded, size: 18),
                  label: const Text('TURBO'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Live Feed Widget ───────────────────────────────────────────────────────

class _LiveFeedWidget extends StatelessWidget {
  final LiveFeedProvider feed;
  const _LiveFeedWidget({required this.feed});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.terminal_rounded, size: 14, color: AppTheme.mutedColor),
                const SizedBox(width: 8),
                const Text('EVENT LOG', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.mutedColor, letterSpacing: 1)),
                const Spacer(),
                GestureDetector(
                  onTap: () => feed.clear(),
                  child: const Text('CLEAR', style: TextStyle(fontSize: 9, color: AppTheme.mutedColor)),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: feed.items.length,
              itemBuilder: (context, index) {
                final item = feed.items[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(text: '[${item.timestamp}] ', style: const TextStyle(color: AppTheme.borderColor, fontSize: 11, fontFamily: 'monospace')),
                        TextSpan(text: item.message, style: TextStyle(color: item.isError ? AppTheme.errorColor : AppTheme.textColor, fontSize: 12, fontFamily: 'monospace')),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Quick Stats ────────────────────────────────────────────────────────────

class _QuickStatsRow extends StatelessWidget {
  final CampaignProvider campaigns;
  const _QuickStatsRow({required this.campaigns});

  @override
  Widget build(BuildContext context) {
    final completed = campaigns.allCampaigns.where((c) => c.status == 'complete').length;
    final totalMentions = campaigns.allCampaigns.fold(0, (sum, c) => sum + c.lastMentionedIndex);

    return Row(
      children: [
        _StatBox(label: 'COMPLETED', value: completed.toString(), icon: Icons.done_all_rounded, color: AppTheme.successColor),
        const SizedBox(width: 12),
        _StatBox(label: 'TOTAL REACH', value: totalMentions.toString(), icon: Icons.groups_rounded, color: AppTheme.accentColor),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatBox({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 12),
            Text(value, style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.mutedColor)),
          ],
        ),
      ),
    );
  }
}

// ─── Stealth Link Status (Passive Relay) ──────────────────────────────────

class _StealthLinkStatusBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.successColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.successColor.withOpacity(0.2)),
      ),
      child: const Row(
        children: [
          Icon(Icons.wifi_tethering_rounded, color: AppTheme.successColor, size: 18),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('STEALTH LINK: ACTIVE', 
                    style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.successColor, fontSize: 11, letterSpacing: 1)),
                Text('Mobile Data Relay active. Postings are encrypted & protected.', 
                    style: TextStyle(color: AppTheme.mutedColor, fontSize: 10)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
class _LeadForgeAccessCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primaryColor.withOpacity(0.15), AppTheme.cardColor],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_fix_high_rounded, color: AppTheme.primaryColor, size: 20),
              const SizedBox(width: 8),
              const Text('LEADFORGE ENGINE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.primaryColor, letterSpacing: 1)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: AppTheme.primaryColor, borderRadius: BorderRadius.circular(4)),
                child: const Text('BETA', style: TextStyle(color: Colors.black, fontSize: 8, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Mint & Scrape Leads', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textColor)),
          const Text('Generate millions of fresh WhatsApp leads in seconds, or clean your existing database.', style: TextStyle(fontSize: 12, color: AppTheme.mutedColor)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MinterScreen())),
              icon: const Icon(Icons.rocket_launch_rounded, size: 18),
              label: const Text('OPEN LEADFORGE', style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.black),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScrubScreen())),
              icon: const Icon(Icons.cleaning_services_rounded, size: 18),
              label: const Text('OPEN SCRUB TOOL', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
