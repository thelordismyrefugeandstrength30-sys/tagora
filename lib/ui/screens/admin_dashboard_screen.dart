import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';
import 'auth_screen.dart';
import '../../services/auth_service.dart';
import 'package:provider/provider.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: const Text('GOD MODE', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.exit_to_app, color: AppTheme.errorColor),
            onPressed: () async {
              await context.read<AuthService>().signOut();
              if (context.mounted) {
                Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AuthScreen()));
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Platform Overview', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.textColor)),
            const SizedBox(height: 24),
            _buildMetricsGrid(),
            const SizedBox(height: 32),
            const Text('Revenue Velocity', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textColor)),
            const SizedBox(height: 16),
            _buildRevenueChart(),
            const SizedBox(height: 32),
            const Text('Subscriber Pipeline', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textColor)),
            const SizedBox(height: 16),
            _buildSubscriberList(),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricsGrid() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        int totalUsers = 0;
        int proUsers = 0;
        
        if (snapshot.hasData) {
          totalUsers = snapshot.data!.docs.length;
          proUsers = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['plan'] == 'Professional' || data['plan'] == 'Enterprise';
          }).length;
        }

        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 1.5,
          children: [
            _MetricCard(title: 'Total Users', value: totalUsers.toString(), icon: Icons.people_alt_outlined),
            _MetricCard(title: 'Pro Subscribers', value: proUsers.toString(), icon: Icons.diamond_outlined, color: AppTheme.accentColor),
            const _MetricCard(title: 'Active Campaigns', value: 'Live', icon: Icons.campaign_outlined),
            const _MetricCard(title: 'Server Status', value: 'Online', icon: Icons.dns_outlined, color: AppTheme.primaryColor),
          ],
        );
      },
    );
  }

  Widget _buildRevenueChart() {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(show: false),
          titlesData: FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: const [
                FlSpot(0, 1),
                FlSpot(1, 1.5),
                FlSpot(2, 1.4),
                FlSpot(3, 3.4),
                FlSpot(4, 2),
                FlSpot(5, 4.2),
                FlSpot(6, 5),
              ],
              isCurved: true,
              color: AppTheme.primaryColor,
              barWidth: 4,
              isStrokeCapRound: true,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: AppTheme.primaryColor.withOpacity(0.2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubscriberList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').orderBy('created_at', descending: true).limit(10).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Text('No users yet.', style: TextStyle(color: AppTheme.mutedColor));

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const Divider(color: AppTheme.borderColor),
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final email = data['email'] ?? 'Unknown User';
            final plan = data['plan'] ?? 'Free';
            final credits = data['credits'] ?? 0;
            
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppTheme.primaryColor.withOpacity(0.2),
                child: const Icon(Icons.person, color: AppTheme.primaryColor),
              ),
              title: Text(email, style: const TextStyle(color: AppTheme.textColor, fontWeight: FontWeight.bold)),
              subtitle: Text('$plan Tier • $credits Tokens', style: const TextStyle(color: AppTheme.mutedColor)),
              trailing: const Icon(Icons.chevron_right, color: AppTheme.mutedColor),
            );
          },
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color? color;

  const _MetricCard({required this.title, required this.value, required this.icon, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color?.withOpacity(0.5) ?? AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color ?? AppTheme.mutedColor),
          const Spacer(),
          Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color ?? AppTheme.textColor)),
          Text(title, style: const TextStyle(fontSize: 12, color: AppTheme.mutedColor)),
        ],
      ),
    );
  }
}
