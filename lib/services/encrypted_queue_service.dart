import 'dart:convert';
import 'dart:math';
import 'secure_storage_service.dart';
import 'package:encrypt/encrypt.dart' as enc;

/// ─── Encrypted Queue Service ──────────────────────────────────────────────
/// Thread-safe AES-256-CBC encrypted local queue for all sensitive data:
/// session auth tokens, campaign configs, pending lead batches.
/// The AES key is generated once per install and stored in Android Keystore /
/// iOS Keychain via SecureStorageService (hardware-backed on modern devices).
class EncryptedQueueService {
  static final EncryptedQueueService instance = EncryptedQueueService._();
  EncryptedQueueService._();

  static final _secureStorage = SecureStorageService.instance;

  static const _keyAlias = 'tagora_aes_key_v1';
  enc.Key? _key;
  bool _initialised = false;

  /// Call once at app startup (in main.dart).
  Future<void> init() async {
    if (_initialised) return;
    String? storedKey = await _secureStorage.read(key: _keyAlias);
    if (storedKey == null) {
      // Generate random 256-bit key and persist it
      final rng = Random.secure();
      final keyBytes = List<int>.generate(32, (_) => rng.nextInt(256));
      storedKey = base64Encode(keyBytes);
      await _secureStorage.write(key: _keyAlias, value: storedKey);
      print('[EncryptedQueue] New AES-256 key generated and stored in Keychain/Keystore.');
    }
    _key = enc.Key(base64Decode(storedKey));
    _initialised = true;
    print('[EncryptedQueue] Encryption engine initialised.');
  }

  /// Encrypt a plain string and return base64(iv + ciphertext).
  String encrypt(String plainText) {
    _assertInit();
    final iv = enc.IV.fromSecureRandom(16);
    final encrypter = enc.Encrypter(enc.AES(_key!, mode: enc.AESMode.cbc));
    final encrypted = encrypter.encrypt(plainText, iv: iv);
    // Store IV (16 bytes) + ciphertext together so we can recover later
    final combined = base64Encode([...iv.bytes, ...encrypted.bytes]);
    return combined;
  }

  /// Decrypt a base64(iv + ciphertext) string back to plain text.
  String decrypt(String combined) {
    _assertInit();
    final raw = base64Decode(combined);
    final iv = enc.IV(raw.sublist(0, 16));
    final cipherBytes = raw.sublist(16);
    final encrypter = enc.Encrypter(enc.AES(_key!, mode: enc.AESMode.cbc));
    return encrypter.decrypt(enc.Encrypted(cipherBytes), iv: iv);
  }

  /// Encrypt a Map and return encrypted string.
  String encryptMap(Map<String, dynamic> data) {
    return encrypt(jsonEncode(data));
  }

  /// Decrypt an encrypted string back to a Map.
  Map<String, dynamic> decryptMap(String encrypted) {
    return Map<String, dynamic>.from(jsonDecode(decrypt(encrypted)));
  }

  /// Securely store a key-value pair (e.g., session token).
  Future<void> secureWrite(String key, String value) async {
    final encryptedValue = encrypt(value);
    await _secureStorage.write(key: 'eq_$key', value: encryptedValue);
  }

  /// Retrieve and decrypt a securely stored value.
  Future<String?> secureRead(String key) async {
    final raw = await _secureStorage.read(key: 'eq_$key');
    if (raw == null) return null;
    try {
      return decrypt(raw);
    } catch (_) {
      return null;
    }
  }

  /// Delete a securely stored value.
  Future<void> secureDelete(String key) async {
    await _secureStorage.delete(key: 'eq_$key');
  }

  void _assertInit() {
    if (!_initialised || _key == null) {
      throw StateError(
          '[EncryptedQueue] Not initialised. Call EncryptedQueueService.instance.init() first.');
    }
  }
}
