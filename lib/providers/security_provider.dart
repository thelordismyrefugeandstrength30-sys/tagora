import 'dart:io';
import 'package:flutter/foundation.dart';
import '../services/device_fingerprint_service.dart';

class SecurityProvider extends ChangeNotifier {
  String _deviceId = '';
  bool _isSecure = true;
  bool _initialized = false;

  String get deviceId => _deviceId;
  bool get isSecure => _isSecure;
  bool get initialized => _initialized;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      // Use the new Hardware Fingerprint instead of just the simple ID
      _deviceId = await DeviceFingerprintService.getFingerprint();
      
      if (Platform.isAndroid || Platform.isIOS) {
        // Strict production check
        _isSecure = !kDebugMode; 
      } else {
        _isSecure = false;
      }
    } catch (_) {
      _deviceId = 'fallback_secure_id';
      _isSecure = false;
    }
    _initialized = true;
    notifyListeners();
  }
}
