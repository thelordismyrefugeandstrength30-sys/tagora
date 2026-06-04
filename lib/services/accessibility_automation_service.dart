import 'dart:collection';
import 'package:flutter/foundation.dart';
import '../core/database/database_helper.dart';
import '../data/models/campaign.dart';
import '../providers/wallet_provider.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'stealth_companion_service.dart';
import 'foreground_automation_service.dart';
import 'dart:convert';
import 'notification_service.dart';

/// Campaign automation controller.
/// Routes execution through the local StealthCompanionService.
class AccessibilityAutomationService extends ChangeNotifier {
  static final AccessibilityAutomationService _instance =
      AccessibilityAutomationService._internal();
  factory AccessibilityAutomationService() => _instance;
  AccessibilityAutomationService._internal();

  bool _isRunning = false;
  Campaign? _currentCampaign;
  WalletProvider? _walletProvider;
  final Queue<Campaign> _campaignQueue = Queue<Campaign>();

  bool get isRunning => _isRunning;
  Campaign? get currentCampaign => _currentCampaign;

  void attachWalletProvider(WalletProvider wp) {
    _walletProvider = wp;
  }

  Future<String?> startCampaign(dynamic campaignOrId) async {
    Campaign? campaign;
    if (campaignOrId is Campaign) {
      campaign = campaignOrId;
    } else if (campaignOrId is int) {
      campaign = await DatabaseHelper.instance.getCampaign(campaignOrId);
    }

    if (campaign == null) {
      return 'Campaign not found.';
    }

    // Guard: wallet must have tokens
    if (_walletProvider != null && _walletProvider!.tokens <= 0) {
      return 'Insufficient credits. Please top up your wallet.';
    }

    // Guard: companion must be linked
    if (!StealthCompanionService.instance.isSessionLinked) {
      return 'WhatsApp companion not linked. Complete Step 5 first.';
    }

    if (_isRunning) {
      _campaignQueue.add(campaign);
      await DatabaseHelper.instance.updateCampaign(campaign.copyWith(status: 'queued'));
      notifyListeners();
      return 'Campaign queued successfully. It will start when the current one finishes.';
    }

    try {
      _currentCampaign = campaign;
      _isRunning = true;
      await DatabaseHelper.instance.updateCampaign(campaign.copyWith(status: 'running'));
      notifyListeners();

      // Start foreground service to prevent OS kill
      await ForegroundAutomationService.start(campaign.id!);

      // PRE-FLIGHT SYNC SEQUENCE
      // Force WhatsApp to refresh contacts database so VCF imports are instantly visible
      try {
        final intent = const AndroidIntent(
          action: 'android.intent.action.VIEW',
          data: 'whatsapp://contacts',
          flags: [Flag.FLAG_ACTIVITY_NEW_TASK],
        );
        await intent.launch();
        print('[Engine] Fired WhatsApp Contact Sync Intent. Waiting 15s for WhatsApp DB mapping...');
        
        // Wait 15 seconds for WhatsApp to map the new marker codes
        await Future.delayed(const Duration(seconds: 15));
      } catch (e) {
        print('[Engine] Failed to trigger WhatsApp sync intent: $e');
      }

      // Load leads from local DB
      final leadsList =
          await DatabaseHelper.instance.getLeadsForCampaign(campaign.id!);
      final leadsMapped = leadsList
          .map((l) => {
                'name': '${l.originalName} ${campaign!.markerCode}',
                'phone': l.phoneNumber,
              })
          .toList();

      final caption = campaign.configJson != null
          ? (jsonDecode(campaign.configJson!)['caption'] as String? ??
              'Status update!')
          : 'Status update!';

      final antiBanMutation = campaign.configJson != null
          ? (jsonDecode(campaign.configJson!)['anti_ban_mutation'] as bool? ?? true)
          : true;

      // Run campaign in background via companion engine
      StealthCompanionService.instance
          .processStealthCampaignMentions(
        leadsMapped,
        caption,
        campaign.vaultMediaPath ?? campaign.mediaPath,
        antiBanMutation: antiBanMutation,
        onProgress: (done, total) {
          _currentCampaign =
              _currentCampaign?.copyWith(lastMentionedIndex: done);
          ForegroundAutomationService.updateNotification(done, total);
          NotificationService.instance.showProgressNotification(
            id: campaign!.id ?? 1,
            title: 'Tagora Campaign Active',
            body: 'Sending mentions: $done of $total completed',
            progress: done,
            maxProgress: total,
          );
          notifyListeners();
        },
      )
          .then((success) async {
        await DatabaseHelper.instance.updateCampaign(_currentCampaign!.copyWith(status: 'complete'));
        _isRunning = false;
        _currentCampaign = null;
        notifyListeners();
        await ForegroundAutomationService.stop();
        await NotificationService.instance.cancel(campaign!.id ?? 1);
        _checkQueue();
      });

      return null; // Success
    } catch (e) {
      _isRunning = false;
      notifyListeners();
      _checkQueue();
      return 'Critical failure: ${e.toString()}';
    }
  }

  void _checkQueue() {
    if (_campaignQueue.isNotEmpty && !_isRunning) {
      final nextCampaign = _campaignQueue.removeFirst();
      startCampaign(nextCampaign);
    }
  }

  Future<void> stopCampaign() async {
    StealthCompanionService.instance.stopCampaign();
    await ForegroundAutomationService.stop();
    if (_currentCampaign != null) {
      await DatabaseHelper.instance.updateCampaign(_currentCampaign!.copyWith(status: 'paused'));
    }
    _isRunning = false;
    _currentCampaign = null;
    notifyListeners();
    _checkQueue();
  }

  void updateProgress(int index) {
    if (_currentCampaign != null) {
      _currentCampaign = _currentCampaign!.copyWith(lastMentionedIndex: index);
      notifyListeners();
    }
  }
}
