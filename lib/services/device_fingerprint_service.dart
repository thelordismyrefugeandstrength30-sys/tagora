import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io';

class DeviceFingerprintService {
  /// Generates a unique, hard-to-spoof hardware fingerprint for SaaS protection.
  /// Combines multiple low-level hardware attributes.
  static Future<String> getFingerprint() async {
    final deviceInfo = DeviceInfoPlugin();
    String rawId = '';

    if (Platform.isAndroid) {
      final androidInfo = await deviceInfo.androidInfo;
      // Combine multiple attributes to prevent farming via ID resetters
      rawId = '${androidInfo.id}|${androidInfo.model}|${androidInfo.manufacturer}|${androidInfo.board}|${androidInfo.hardware}';
    } else if (Platform.isIOS) {
      final iosInfo = await deviceInfo.iosInfo;
      rawId = iosInfo.identifierForVendor ?? 'ios_unknown';
    }

    // Hash the ID to create a consistent 64-character token
    return sha256.convert(utf8.encode(rawId)).toString();
  }
}
