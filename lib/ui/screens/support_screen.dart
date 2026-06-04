import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  Future<void> _launchWhatsApp(BuildContext context) async {
    // Replace with the official support number when ready
    final url = Uri.parse("https://wa.me/2340000000000?text=Hello%20Tagora%20Support,%20I%20need%20assistance.");
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open WhatsApp. Is it installed?')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: const Text('Support & FAQ'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                Text(
                  'Frequently Asked Questions',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textColor),
                ),
                SizedBox(height: 16),
                _FaqItem(question: 'Is my WhatsApp account safe?', answer: 'Yes. TagoraFlow uses smart delay algorithms to ensure your automation appears as organic, manual interaction. To maintain the highest trust score with WhatsApp, we recommend using our integrated Lead Scrubbing tool to avoid messaging inactive or invalid numbers.'),
                _FaqItem(question: 'How does the Credit system work?', answer: '1 Unit = 1 Lead Mention. For example, if you target a list of 5,000 leads, it will consume 5,000 Units. Our system optimizes the delivery for maximum visibility.'),
                _FaqItem(question: 'What is the "Lead Scrubbing" tool?', answer: 'This is a premium validation engine that cleans your database. It identifies and removes inactive numbers before you start your campaign, ensuring your account only interacts with valid leads. This significantly boosts your conversion rate and protects your account health.'),
                _FaqItem(question: 'Can I use videos in my campaigns?', answer: 'Yes! Video support is available for all tiers above Starter. Our high-speed rendering engine ensures your media is optimized for fast delivery.'),
                _FaqItem(question: 'What is the LeadForge engine?', answer: 'LeadForge is our high-speed contact generation tool. It allows you to mint thousands of potential leads based on specific network carriers and countries, giving you an endless supply of fresh prospects.'),
                _FaqItem(question: 'How does the Cloud Automation work?', answer: 'TagoraFlow processes your campaigns on our powerful, secure cloud servers. This means your phone doesn\'t have to stay awake or store massive contact lists locally. The cloud handles the heavy lifting.'),
                _FaqItem(question: 'What happens if my campaign is interrupted?', answer: 'TagoraFlow has an auto-resume feature. If your connection drops or you close the app, the system saves your exact progress and resumes right where it left off.'),
                _FaqItem(question: 'Are there limits on LeadForge generation?', answer: 'Yes, users on Starter to Elite tiers can generate up to 1 Million leads per batch. Enterprise users can generate up to 50 Million leads in a single batch.'),
                _FaqItem(question: 'What payment methods do you support?', answer: 'We process payments securely via Paystack, supporting major credit/debit cards, bank transfers, USSD, and Mobile Money depending on your region. Prices are displayed in USD but charged in your local currency at current exchange rates.'),
                _FaqItem(question: 'How does the Scrub Pass work?', answer: 'The Scrub Pass is a standalone utility token. It grants you access to the Scrub Engine, allowing you to validate and clean lead lists without needing to upgrade your entire subscription tier.'),
                _FaqItem(question: 'Can I upgrade my tier midway?', answer: 'Yes, your current tokens will roll over to your new plan, and you will immediately unlock the new tier\'s limits, such as higher contact limits and video support.'),
                _FaqItem(question: 'What is the difference between Elite and Enterprise?', answer: 'Elite offers massive scale (50k leads/list, 20 campaigns). Enterprise provides virtually unlimited capacity, custom integrations, dedicated cloud pods, and dedicated account management. Contact our sales team to upgrade to Enterprise.'),
                _FaqItem(question: 'Why do I need to link my WhatsApp number?', answer: 'Linking your WhatsApp number ensures your account is securely authenticated with our cloud servers, preventing unauthorized use of your subscription.'),
                _FaqItem(question: 'Can I change my linked WhatsApp number?', answer: 'For security reasons, your linked WhatsApp number can only be changed once every 30 days. Contact support if you require an emergency reassignment.'),
                _FaqItem(question: 'Is my data secure?', answer: 'Absolutely. All connections between your device and our servers use bank-grade encryption. Your lead data and campaigns cannot be intercepted by third parties.'),
                _FaqItem(question: 'How long do campaigns take to finish?', answer: 'Speed depends on the size of the list. Our algorithms randomize sending intervals between 2 and 15 seconds to mimic human behavior, prioritizing the safety of your account over raw speed.'),
                _FaqItem(question: 'Can I export LeadForge leads to CSV?', answer: 'Yes, once you generate a fresh list, you can download it directly to your device as a CSV file for backup or external use.'),
                _FaqItem(question: 'What countries are supported in LeadForge?', answer: 'Currently, LeadForge supports generating leads for Nigeria, the United States, and the United Kingdom across all major telco prefixes. More regions are added regularly.'),
                _FaqItem(question: 'Who do I contact for custom automation features?', answer: 'We handle custom enterprise integrations upon request. Please contact Enterprise Support via the WhatsApp button below to discuss bespoke development for your company.'),
                SizedBox(height: 32),
              ],
            ),
          ),
          
          // Persistent Support Button Area
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: AppTheme.cardColor,
              border: Border(top: BorderSide(color: AppTheme.borderColor)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Still need assistance?',
                  style: TextStyle(color: AppTheme.mutedColor, fontSize: 14),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: () => _launchWhatsApp(context),
                    icon: const Icon(Icons.chat_bubble_outline, color: AppTheme.bgColor),
                    label: const Text('CHAT WITH SUPPORT', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: AppTheme.bgColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqItem extends StatelessWidget {
  final String question;
  final String answer;

  const _FaqItem({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppTheme.cardColor,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppTheme.borderColor),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: Text(question, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textColor)),
          iconColor: AppTheme.primaryColor,
          collapsedIconColor: AppTheme.mutedColor,
          childrenPadding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
          children: [
            Text(answer, style: const TextStyle(color: AppTheme.mutedColor, height: 1.5)),
          ],
        ),
      ),
    );
  }
}
