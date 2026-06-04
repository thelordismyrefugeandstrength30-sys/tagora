import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/wallet_provider.dart';
import '../../core/database/database_helper.dart';
import '../../services/auth_service.dart';
import '../../services/device_fingerprint_service.dart';
import '../theme/app_theme.dart';
import 'credits_dashboard.dart';
import 'support_screen.dart';
import 'auth_screen.dart';
import '../../data/models/user_profile.dart';
import 'scrub_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  String _primaryNumber = 'Not set';
  String _fingerprint = 'Initializing...';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await DatabaseHelper.instance.getUserProfile();
    final fingerprint = await DeviceFingerprintService.getFingerprint();
    if (mounted) {
      setState(() {
        if (profile != null) _primaryNumber = profile.primaryNumber;
        _fingerprint = fingerprint.substring(0, 16).toUpperCase() + '...';
      });
      // Sync with Cloud for anti-farming check
      final auth = context.read<AuthService>();
      final data = await auth.getCloudData();
      if (data['primary_whatsapp'] != null && mounted) {
        setState(() => _primaryNumber = data['primary_whatsapp']);
      }
    }
  }

  Future<void> _editPhoneNumber() async {
    final controller = TextEditingController(text: _primaryNumber == 'Not set' ? '' : _primaryNumber);
    final auth = context.read<AuthService>();

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        title: const Text('Link WhatsApp Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter the WhatsApp number you will use for automation. This can only be changed once every 30 days.',
                style: TextStyle(fontSize: 12, color: AppTheme.mutedColor)),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: AppTheme.textColor),
              decoration: const InputDecoration(
                labelText: 'WhatsApp Number (+234...)',
                hintText: '+2348000000000',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('CANCEL')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('LINK ACCOUNT'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty && mounted) {
      // 1. Save locally
      await DatabaseHelper.instance.saveUserProfile(UserProfile(primaryNumber: result));
      // 2. Sync to Cloud
      await auth.updateWhatsAppNumber(result);
      setState(() => _primaryNumber = result);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp Account Linked & Locked.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();

    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(title: const Text('Account Profile'), backgroundColor: AppTheme.bgColor),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80), // Extra bottom padding for visibility
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Profile Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.cardColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppTheme.primaryColor.withOpacity(0.2),
                    child: const Icon(Icons.person_rounded, color: AppTheme.primaryColor, size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.read<AuthService>().user?.email ?? 
                          context.read<AuthService>().user?.phoneNumber ?? 
                          'User ID: ${context.read<AuthService>().user?.uid.substring(0, 8)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textColor, fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        GestureDetector(
                          onTap: _editPhoneNumber,
                          child: Row(
                            children: [
                              const Icon(Icons.phone_android_rounded, color: AppTheme.primaryColor, size: 14),
                              const SizedBox(width: 4),
                              Text(_primaryNumber, style: const TextStyle(color: AppTheme.primaryColor, fontSize: 12, fontWeight: FontWeight.bold)),
                              const SizedBox(width: 4),
                              const Icon(Icons.edit, color: AppTheme.mutedColor, size: 10),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: AppTheme.goldGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'VERIFIED',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Quick Access Tools
            Text('Enterprise Tools', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ToolShortcut(
                    icon: Icons.auto_fix_high_rounded,
                    title: 'LeadForge',
                    subtitle: 'Mint fresh leads',
                    color: AppTheme.primaryColor,
                    onTap: () {
                      // Navigate to minter (LeadForge)
                      Navigator.pushNamed(context, '/minter'); // Assuming routing is set up, or use Navigator.push
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ToolShortcut(
                    icon: Icons.cleaning_services_rounded,
                    title: 'Scrub Engine',
                    subtitle: 'Validate numbers',
                    color: AppTheme.accentColor,
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const ScrubScreen()));
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Subscription Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primaryColor.withOpacity(0.15), AppTheme.cardColor],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Credit Vault', style: Theme.of(context).textTheme.headlineSmall),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: wallet.isExpired ? AppTheme.errorColor : AppTheme.primaryColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(wallet.planType,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('${wallet.tokens} tokens remaining',
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppTheme.textColor)),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreditsDashboard())),
                      icon: const Icon(Icons.upgrade_rounded, color: Colors.black),
                      label: const Text('Add Credits'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Hardware Fingerprint Info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.fingerprint_rounded, color: AppTheme.mutedColor, size: 16),
                      SizedBox(width: 8),
                      Text('HARDWARE SIGNATURE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.mutedColor, letterSpacing: 1)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(_fingerprint, style: const TextStyle(fontFamily: 'monospace', color: AppTheme.mutedColor, fontSize: 13)),
                  const SizedBox(height: 4),
                  const Text('This ID uniquely links your enterprise vault to this physical hardware.', style: TextStyle(fontSize: 11, color: AppTheme.mutedColor)),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Security Info
            _InfoTile(icon: Icons.security_rounded, title: 'Device Lock', subtitle: 'Hardware-level integrity active', color: AppTheme.successColor),
            _InfoTile(icon: Icons.cloud_sync_rounded, title: 'Vault Sync', subtitle: 'Real-time credit synchronization enabled', color: AppTheme.primaryColor),
            
            // Support Gateway
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())),
              child: const _InfoTile(
                icon: Icons.help_outline_rounded, 
                title: 'Support & FAQ', 
                subtitle: 'Get assistance and view common questions', 
                color: AppTheme.accentColor
              ),
            ),
            
            _InfoTile(icon: Icons.verified_user_rounded, title: 'App Version', subtitle: 'TagoraFlow v16.0 (Enterprise Gold)', color: AppTheme.mutedColor),
            
            const SizedBox(height: 24),
            
            // Logout Button
            OutlinedButton.icon(
              onPressed: () async {
                await context.read<AuthService>().signOut();
                if (mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                    (route) => false,
                  );
                }
              },
              icon: const Icon(Icons.logout_rounded, color: AppTheme.errorColor, size: 20),
              label: const Text('SIGN OUT', style: TextStyle(color: AppTheme.errorColor, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppTheme.errorColor),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),

            const SizedBox(height: 40),
            
            // Developer Branding
            Center(
              child: Column(
                children: [
                  Text(
                    'Built by BML',
                    style: TextStyle(
                      color: AppTheme.primaryColor.withOpacity(0.8),
                      fontSize: 14,
                      letterSpacing: 3,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'STRATEGIC AUTOMATION STUDIO',
                    style: TextStyle(
                      color: AppTheme.mutedColor,
                      fontSize: 8,
                      letterSpacing: 2,
                      fontWeight: FontWeight.bold,
                    ),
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

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _InfoTile({required this.icon, required this.title, required this.subtitle, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textColor, fontSize: 14)),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.mutedColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolShortcut extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ToolShortcut({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textColor, fontSize: 14)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: AppTheme.mutedColor, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}
