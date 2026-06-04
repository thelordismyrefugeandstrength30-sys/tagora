import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'minter_screen.dart';
import 'scrub_screen.dart';

class AudienceScreen extends StatefulWidget {
  const AudienceScreen({super.key});

  @override
  State<AudienceScreen> createState() => _AudienceScreenState();
}

class _AudienceScreenState extends State<AudienceScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: const Text('Audience & CRM', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppTheme.bgColor,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: AppTheme.mutedColor,
          tabs: const [
            Tab(icon: Icon(Icons.hub_rounded), text: 'LeadForge Engine'),
            Tab(icon: Icon(Icons.cleaning_services_rounded), text: 'Scrub Engine'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          MinterScreen(),
          ScrubScreen(),
        ],
      ),
    );
  }
}
