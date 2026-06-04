import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import '../data/models/lead.dart';
import '../data/models/campaign.dart';

class VcfEngine {
  static final VcfEngine _instance = VcfEngine._internal();
  factory VcfEngine() => _instance;
  VcfEngine._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/launcher_icon');
    const settings = InitializationSettings(android: android);
    await _notifications.initialize(settings);
  }

  /// Generates a VCF file and returns the path.
  Future<String?> generateVcf(Campaign campaign, List<Lead> leads) async {
    try {
      if (leads.isEmpty) return null;

      final buffer = StringBuffer();
      for (final lead in leads) {
        final vcfName = '${lead.originalName} ${campaign.markerCode}';
        buffer.writeln('BEGIN:VCARD');
        buffer.writeln('VERSION:3.0');
        buffer.writeln('FN:$vcfName');
        buffer.writeln('TEL;TYPE=CELL:${lead.phoneNumber}');
        buffer.writeln('END:VCARD');
      }

      Directory dir = await getTemporaryDirectory();
      final filename = '${campaign.markerCode}_contacts.vcf';
      final file = File('${dir.path}/$filename');
      await file.writeAsString(buffer.toString());

      debugPrint('VCF Generated at: ${file.path}');
      return file.path;
    } catch (e) {
      debugPrint('VCF Error: $e');
      return null;
    }
  }

  /// Triggers the Android Contact System to import the VCF file.
  Future<void> triggerImport(String vcfPath) async {
    if (!Platform.isAndroid) return;

    try {
      final intent = AndroidIntent(
        action: 'android.intent.action.VIEW',
        data: 'file://$vcfPath',
        type: 'text/x-vcard',
        flags: [Flag.FLAG_ACTIVITY_NEW_TASK, Flag.FLAG_GRANT_READ_URI_PERMISSION],
      );
      await intent.launch();
    } catch (e) {
      debugPrint('Import Intent Error: $e');
    }
  }

  Future<void> _showNotification(String filename, String path) async {
    await _notifications.show(
      1,
      'VCF Generated!',
      '$filename saved to Downloads. Tap to import.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'vcf_channel',
          'VCF Files',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: path,
    );
  }
}
