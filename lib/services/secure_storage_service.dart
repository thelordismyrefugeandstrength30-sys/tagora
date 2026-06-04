import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Production-grade secure local data encryption wrapper.
/// Forces Android Keystore (EncryptedSharedPreferences) and iOS Keychain storage with hardware protection bounds.
class SecureStorageService {
  SecureStorageService._internal();
  static final SecureStorageService instance = SecureStorageService._internal();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      resetOnError: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  /// Reads secure value from hardware backed storage container
  Future<String?> read({required String key}) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  /// Writes secure value into hardware backed storage container
  Future<void> write({required String key, required String value}) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      // Gracefully handle hardware sync anomalies
    }
  }

  /// Deletes key from secure storage
  Future<void> delete({required String key}) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {}
  }

  /// Complete purge of secure storage compartment
  Future<void> clearAll() async {
    try {
      await _storage.deleteAll();
    } catch (_) {}
  }
}
