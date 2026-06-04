import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/campaign_provider.dart';
import '../providers/wallet_provider.dart';
import '../services/auth_service.dart';
import '../services/accessibility_automation_service.dart';
import 'screens/dashboard_screen.dart';
import 'screens/campaigns_screen.dart';
import 'screens/account_screen.dart';
import 'wizard/wizard_screen.dart';
import '../ui/theme/app_theme.dart';
import '../core/database/database_helper.dart';
import 'widgets/walkthrough_overlay.dart';
import '../services/secure_storage_service.dart';

class MainScreen extends StatefulWidget {
  final int initialTab;
  const MainScreen({super.key, this.initialTab = 0});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late int _currentIndex;
  late final PageController _pageController;
  bool _showWalkthrough = false;

  final _storage = SecureStorageService.instance;

  final List<_NavItem> _navItems = const [
    _NavItem(icon: Icons.dashboard_rounded,      label: 'Dashboard'),
    _NavItem(icon: Icons.campaign_rounded,        label: 'Campaigns'),
    _NavItem(icon: Icons.add_circle_rounded,      label: 'New'),
    _NavItem(icon: Icons.manage_accounts_rounded, label: 'Account'),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab;
    _pageController = PageController(initialPage: widget.initialTab);
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthService>();
      final wp = context.read<WalletProvider>();
      
      // SaaS Vault: Link Auth to Wallet for Cloud Sync
      wp.updateAuthService(auth);
      
      context.read<CampaignProvider>().loadState();
      AccessibilityAutomationService().attachWalletProvider(wp);
      
      _checkFirstTime();
    });
  }

  Future<void> _checkFirstTime() async {
    final done = await _storage.read(key: 'tutorial_complete');
    if (done != 'true') {
      setState(() => _showWalkthrough = true);
    }
  }

  void _onWalkthroughComplete() async {
    await _storage.write(key: 'tutorial_complete', value: 'true');
    setState(() => _showWalkthrough = false);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabTapped(int index) {
    setState(() => _currentIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          DashboardScreen(),
          CampaignsScreen(),
          WizardScreen(),
          AccountScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          border: Border(top: BorderSide(color: AppTheme.borderColor, width: 1)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(_navItems.length, (i) {
                final item = _navItems[i];
                final isActive = _currentIndex == i;
                final isNew = i == 2; // FAB-style center button

                if (isNew) {
                  return GestureDetector(
                    onTap: () => _onTabTapped(i),
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 4))],
                      ),
                      child: const Icon(Icons.add_rounded, color: Colors.black, size: 28),
                    ),
                  );
                }

                return GestureDetector(
                  onTap: () => _onTabTapped(i),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isActive ? AppTheme.primaryColor.withOpacity(0.12) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(item.icon,
                            color: isActive ? AppTheme.primaryColor : AppTheme.mutedColor,
                            size: 24),
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
                            color: isActive ? AppTheme.primaryColor : AppTheme.mutedColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
      extendBody: true,
      floatingActionButton: _showWalkthrough ? WalkthroughOverlay(onComplete: _onWalkthroughComplete) : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}
