import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class LegalConsentScreen extends StatelessWidget {
  const LegalConsentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: const Text('Legal & Compliance', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppTheme.bgColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppTheme.textColor),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'TagoraFlow End User License Agreement (EULA), Terms of Service, and Anti-Spam Policy',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.textColor),
              ),
              const SizedBox(height: 16),
              _buildSection(
                '1. Acceptance of Terms',
                'By initializing, accessing, or using the TagoraFlow application and its accompanying automation services, you ("User") explicitly agree to be bound by these Terms of Service. If you do not agree to these terms, you must not use the application.',
              ),
              _buildSection(
                '2. Automation and Anti-Spam Policy',
                'TagoraFlow provides an automation engine for legitimate, solicited communication. The User explicitly agrees NOT to use the platform for sending unsolicited promotional messages, spam, or malicious content. The User is solely responsible for ensuring compliance with Meta Platforms, Inc. Terms of Service regarding WhatsApp usage.',
              ),
              _buildSection(
                '3. Indemnification and Limitation of Liability',
                'To the maximum extent permitted by applicable law, TagoraFlow, its developers, and affiliated entities shall NOT be held liable for any damages, loss of data, loss of business, or the suspension, banning, or termination of any WhatsApp accounts resulting from the use of this software.\n\nThe User explicitly indemnifies and holds harmless TagoraFlow against any claims, damages, liabilities, costs, and expenses (including legal fees) arising from the User\'s violation of any third-party policies (including WhatsApp\'s Terms of Service).',
              ),
              _buildSection(
                '4. Data Privacy and Local Execution',
                'TagoraFlow operates via a "Native Companion" architecture. Core processing occurs locally on the User\'s device. TagoraFlow does not centrally harvest, sell, or distribute the User\'s contact lists or leads. However, the User is solely responsible for complying with GDPR, CCPA, and any local data privacy regulations regarding the acquisition and storage of their leads.',
              ),
              _buildSection(
                '5. Service Availability and Termination',
                'We reserve the right to suspend or terminate access to the TagoraFlow enterprise service at our sole discretion, without prior notice or liability, for any reason whatsoever, including without limitation if you breach the Terms.',
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text(
                    'I UNDERSTAND AND AGREE',
                    style: TextStyle(color: AppTheme.bgColor, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: const TextStyle(fontSize: 14, color: AppTheme.mutedColor, height: 1.6),
          ),
        ],
      ),
    );
  }
}
