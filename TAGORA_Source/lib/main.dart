import 'package:flutter/material.dart';
import 'ui/theme/app_theme.dart';
import 'ui/wizard/wizard_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TagoraApp());
}

class TagoraApp extends StatelessWidget {
  const TagoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tagora',
      theme: AppTheme.theme,
      home: const WizardScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
