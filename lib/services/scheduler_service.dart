import 'dart:isolate';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import '../core/database/database_helper.dart';
import '../services/accessibility_automation_service.dart';

class SchedulerService {
  static Future<void> init() async {
    await AndroidAlarmManager.initialize();
  }

  static Future<void> scheduleCampaign(int campaignId, DateTime time) async {
    await AndroidAlarmManager.oneShotAt(
      time,
      campaignId, // Using campaignId as the unique alarm ID
      alarmCallback,
      exact: true,
      wakeup: true,
      rescheduleOnReboot: true,
    );
  }

  static Future<void> cancelCampaign(int campaignId) async {
    await AndroidAlarmManager.cancel(campaignId);
  }
}

@pragma('vm:entry-point')
void alarmCallback(int id) async {
  // This runs in a separate isolate when the alarm fires
  final campaignId = id;
  
  // 1. Mark campaign as ready in DB
  final campaign = await DatabaseHelper.instance.getCampaign(campaignId);
  if (campaign != null && campaign.status != 'archived') {
    await DatabaseHelper.instance.updateCampaign(campaign.copyWith(status: 'ready'));
    
    // 2. Start the automation
    await AccessibilityAutomationService().startCampaign(campaignId);
  }
}
