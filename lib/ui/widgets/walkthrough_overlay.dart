import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class WalkthroughOverlay extends StatefulWidget {
  final VoidCallback onComplete;
  const WalkthroughOverlay({super.key, required this.onComplete});

  @override
  State<WalkthroughOverlay> createState() => _WalkthroughOverlayState();
}

class _WalkthroughOverlayState extends State<WalkthroughOverlay> {
  int _currentStep = 0;

  final List<Map<String, String>> _steps = [
    {
      'title': 'Welcome to TagoraFlow',
      'body': 'Your enterprise command center for automated WhatsApp dominance. Let’s take a 30-second tour.',
      'icon': '🚀',
    },
    {
      'title': 'The Campaign Wizard',
      'body': 'Create high-converting status mentions in 6 simple steps. Tap the "+" icon to start your first journey.',
      'icon': '🧙‍♂️',
    },
    {
      'title': 'LeadForge Engine',
      'body': 'Need fresh prospects? Use LeadForge to mint or scrape thousands of verified leads in seconds.',
      'icon': '⚒️',
    },
    {
      'title': 'SaaS Scrubbing',
      'body': 'Protect your account health by rinsing your leads through our proprietary validation tool.',
      'icon': '🛡️',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final step = _steps[_currentStep];

    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.85),
      body: Center(
        child: Container(
          width: MediaQuery.of(context).size.width * 0.85,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppTheme.cardColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.3)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(step['icon']!, style: const TextStyle(fontSize: 48)),
              const SizedBox(height: 24),
              Text(
                step['title']!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textColor),
              ),
              const SizedBox(height: 16),
              Text(
                step['body']!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.mutedColor, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: widget.onComplete,
                    child: const Text('SKIP', style: TextStyle(color: AppTheme.mutedColor)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (_currentStep < _steps.length - 1) {
                        setState(() => _currentStep++);
                      } else {
                        widget.onComplete();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(_currentStep == _steps.length - 1 ? 'GET STARTED' : 'NEXT'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_steps.length, (index) => Container(
                  width: 8, height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _currentStep == index ? AppTheme.primaryColor : AppTheme.mutedColor.withValues(alpha: 0.3),
                  ),
                )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
