import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../../providers/campaign_provider.dart';
import '../../../providers/wallet_provider.dart';
import '../wizard_widgets.dart';
import '../../theme/app_theme.dart';

class Step6Media extends StatefulWidget {
  final VoidCallback onFinish;
  const Step6Media({super.key, required this.onFinish});

  @override
  State<Step6Media> createState() => _Step6MediaState();
}

class _Step6MediaState extends State<Step6Media> {
  String? _mediaPath;
  bool _antiBanEnabled = true;
  final _captionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final draft = context.read<CampaignProvider>().draftCampaign;
    _mediaPath = draft?.mediaPath;
    _antiBanEnabled = draft?.config['anti_ban_mutation'] ?? true;
  }

  Future<void> _pickMedia(bool isVideo) async {
    final wallet = context.read<WalletProvider>();
    
    // Enforcement: Media Type Limit
    if (isVideo && wallet.allowedMedia == AllowedMedia.imagesOnly) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.scaffoldColor,
          title: const Text('Upgrade Required', style: TextStyle(color: Colors.orange)),
          content: Text(
            'Your current "${wallet.planType}" plan only supports Image broadcasts.\n\n'
            'Video broadcasting is a premium feature. Upgrade to the Standard tier to unlock video payloads.',
            style: const TextStyle(color: AppTheme.textColor),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('DISMISS', style: TextStyle(color: AppTheme.mutedColor)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                // Trigger navigation to upgrade screen (simplified)
              },
              child: const Text('UPGRADE NOW', style: TextStyle(color: AppTheme.primaryColor)),
            ),
          ],
        ),
      );
      return;
    }

    final picker = ImagePicker();
    final file = isVideo 
        ? await picker.pickVideo(source: ImageSource.gallery)
        : await picker.pickImage(source: ImageSource.gallery);

    if (file != null) {
      // Enforcement: File Size Limits (16MB Video, 5MB Image)
      final length = await File(file.path).length();
      final maxBytes = isVideo ? 16 * 1024 * 1024 : 5 * 1024 * 1024;
      
      if (length > maxBytes) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: AppTheme.scaffoldColor,
              title: const Text('File Too Large', style: TextStyle(color: AppTheme.errorColor)),
              content: Text(
                'The selected ${isVideo ? 'video' : 'image'} exceeds the WhatsApp limit.\n\n'
                'Maximum allowed: ${isVideo ? '16MB' : '5MB'}.',
                style: const TextStyle(color: AppTheme.textColor),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('OKAY', style: TextStyle(color: AppTheme.primaryColor)),
                ),
              ],
            ),
          );
        }
        return;
      }

      setState(() => _mediaPath = file.path);
      if (mounted) {
        await context.read<CampaignProvider>().updateDraftMedia(file.path);
      }
    }
  }

  void _onFinish() {
    final wallet = context.read<WalletProvider>();
    final campaignProvider = context.read<CampaignProvider>();
    
    String finalCaption = _captionController.text;
    
    // Enforcement: Character Limit
    if (finalCaption.length > wallet.maxCaptionChars) {
      finalCaption = finalCaption.substring(0, wallet.maxCaptionChars);
    }
    
    // Enforcement: Watermark
    if (wallet.hasWatermark) {
      finalCaption = "$finalCaption\n\nSent via tagora.com";
    }
    
    // Save configuration
    final config = campaignProvider.draftCampaign?.config ?? {};
    config['anti_ban_mutation'] = _antiBanEnabled;
    campaignProvider.updateDraftConfig(config);
    
    campaignProvider.updateCaptionTemplate(finalCaption);
    widget.onFinish();
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();
    
    return WizardStepScaffold(
      icon: Icons.perm_media_rounded,
      title: 'Media Blueprint',
      subtitle: 'Select your visual asset and type your status caption.',
      child: SingleChildScrollView(
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _MediaButton(
                    label: 'IMAGE',
                    icon: Icons.image_rounded,
                    onTap: () => _pickMedia(false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MediaButton(
                    label: 'VIDEO',
                    icon: Icons.videocam_rounded,
                    onTap: () => _pickMedia(true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _captionController,
              maxLength: wallet.maxCaptionChars,
              maxLines: 3,
              style: const TextStyle(color: AppTheme.textColor),
              decoration: InputDecoration(
                labelText: 'Status Caption',
                hintText: 'Type your message...',
                counterText: '${_captionController.text.length}/${wallet.maxCaptionChars}',
                helperText: wallet.hasWatermark ? 'Watermark will be added: tagora.com' : null,
                helperStyle: const TextStyle(color: Colors.orange, fontSize: 10),
              ),
              onChanged: (v) => setState(() {}),
            ),
            const SizedBox(height: 24),
            if (_mediaPath != null)
              Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppTheme.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _mediaPath!.endsWith('.mp4')
                      ? const Center(child: Icon(Icons.play_circle_filled, size: 48, color: AppTheme.primaryColor))
                      : Image.file(File(_mediaPath!), fit: BoxFit.cover),
                ),
              ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.warningColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.warningColor.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: AppTheme.warningColor, size: 20),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'WhatsApp natively restricts video status duration to 90 seconds. Longer videos will be automatically truncated.',
                      style: TextStyle(color: AppTheme.warningColor, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('pHash Media Mutation (Anti-Ban)', style: TextStyle(color: AppTheme.textColor, fontSize: 14, fontWeight: FontWeight.bold)),
              subtitle: const Text('Slightly alters the media signature per campaign to prevent Meta from detecting duplicate bulk uploads.', style: TextStyle(color: AppTheme.mutedColor, fontSize: 11)),
              value: _antiBanEnabled,
              activeColor: AppTheme.primaryColor,
              onChanged: (val) => setState(() => _antiBanEnabled = val),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 24),
            WizardNextButton(
              onTap: _mediaPath != null ? _onFinish : null,
              label: 'FINALIZE BLUEPRINT',
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _MediaButton({required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.primaryColor),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
