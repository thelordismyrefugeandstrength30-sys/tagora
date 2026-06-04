import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'ui/theme/app_theme.dart';
import 'ui/screens/splash_screen.dart';
import 'providers/security_provider.dart';
import 'providers/wallet_provider.dart';
import 'providers/campaign_provider.dart';
import 'providers/live_feed_provider.dart';
import 'services/auth_service.dart';
import 'services/foreground_automation_service.dart';
import 'services/vcf_engine.dart';
import 'services/scheduler_service.dart';
import 'services/notification_service.dart';

import 'services/encrypted_queue_service.dart';
import 'services/integrity_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // 1. Initialize Firebase (The SaaS Vault Engine)
  // Note: Requires google-services.json on Android
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase Boot Error: $e');
  }

  // 2. Infrastructure Hardening Initialization
  try {
    await EncryptedQueueService.instance.init();
    ForegroundAutomationService.init();
    await VcfEngine().init().timeout(const Duration(seconds: 3));
    await SchedulerService.init().timeout(const Duration(seconds: 3));
    await NotificationService.instance.init();
  } catch (e) {
    debugPrint('Init Warning: $e');
  }

  // 3. Security environment integrity audit
  try {
    final audit = await IntegrityService.instance.performEnvironmentAudit();
    if (!audit.isEnvironmentClean) {
      debugPrint('[SECURITY ALERT] Privilege escalation, emulation environment, or package signature tampering identified!');
    }
  } catch (e) {
    debugPrint('Security audit warning: $e');
  }

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {}

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => SecurityProvider()),
        ChangeNotifierProvider(create: (_) => WalletProvider()),
        ChangeNotifierProvider(create: (_) => CampaignProvider()),
        ChangeNotifierProvider(create: (_) => LiveFeedProvider()),
      ],
      child: const TagoraApp(),
    ),
  );
}

class TagoraApp extends StatelessWidget {
  const TagoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tagora',
      theme: AppTheme.theme,
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
