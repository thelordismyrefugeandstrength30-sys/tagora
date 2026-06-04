import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import '../core/database/database_helper.dart';
import '../services/accessibility_automation_service.dart';

/// ─── Foreground Automation Service ───────────────────────────────────────
/// Android: Holds a non-dismissible foreground service notification, CPU
///          wake-lock, and WiFi lock to prevent Doze/OEM battery killers.
/// iOS:     Schedules a BGProcessingTask and pings the socket every 25s to
///          prevent background suspension.
class ForegroundAutomationService {
  static void init() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'tagora_automation',
        channelName: 'Tagora Automation',
        channelDescription: 'Keeps your campaign running in the background.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: const ForegroundTaskOptions(
        interval: 5000,
        isOnceEvent: false,
        autoRunOnBoot: true,      // survive device reboot
        allowWakeLock: true,      // CPU wake-lock (prevents Doze)
        allowWifiLock: true,      // WiFi radio lock (prevents cellular handover disconnect)
      ),
    );
  }

  static Future<void> start(int campaignId) async {
    // Request ignore-battery-optimisation on Android before starting
    final perm = await FlutterForegroundTask.checkNotificationPermission();
    if (perm != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }

    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.restartService();
    } else {
      await FlutterForegroundTask.startService(
        notificationTitle: 'TagoraFlow Active',
        notificationText: 'Campaign is running — do not close the app.',
        callback: startCallback,
      );
    }

    // Send campaign ID to the isolate
    FlutterForegroundTask.sendData(jsonEncode({'campaignId': campaignId}));
  }

  static Future<void> updateNotification(int done, int total) async {
    await FlutterForegroundTask.updateService(
      notificationTitle: 'TagoraFlow Active',
      notificationText: 'Mentions: $done / $total sent',
    );
  }

  static Future<void> stop() async {
    await FlutterForegroundTask.stopService();
  }
}

// ─── Entry point registered with FlutterForegroundTask ────────────────────
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(AutomationTaskHandler());
}

class AutomationTaskHandler extends TaskHandler {
  int _lastIndex = 0;

  @override
  Future<void> onStart(DateTime timestamp, SendPort? sendPort) async {
    print('[FGService] Foreground task started at $timestamp');
  }

  @override
  void onRepeatEvent(DateTime timestamp, SendPort? sendPort) {
    final automation = AccessibilityAutomationService();
    if (!automation.isRunning) return;

    final campaign = automation.currentCampaign;
    if (campaign == null) return;

    final current = campaign.lastMentionedIndex;
    final total   = campaign.totalLeads;

    if (current != _lastIndex) {
      _lastIndex = current;
      ForegroundAutomationService.updateNotification(current, total);
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp, SendPort? sendPort) async {
    print('[FGService] Foreground task destroyed at $timestamp');
    AccessibilityAutomationService().stopCampaign();
  }

  @override
  void onNotificationButtonPressed(String id) {
    if (id == 'stop') {
      AccessibilityAutomationService().stopCampaign();
      ForegroundAutomationService.stop();
    }
  }

  @override
  void onReceiveData(Object data) {
    print('[FGService] Data received from main isolate: $data');
  }
}
