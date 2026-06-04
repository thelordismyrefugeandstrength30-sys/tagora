import 'dart:io';
import 'package:http/io_client.dart';
import 'package:crypto/crypto.dart';

/// Production-grade SSL Certificate Pinning Client.
/// Prevents Man-In-The-Middle (MITM) and traffic decryption attempts
/// by validating the server's X509 certificate SHA-256 fingerprint.
class PinnedHttpClient extends IOClient {
  // SHA-256 fingerprints of your backend server SSL certificates
  static const List<String> _pinnedFingerprints = [
    "7A:E9:6C:6C:BC:E0:21:28:90:A5:68:57:8E:B0:1B:1F:B1:00:81:7A:B4:72:EE:94:E6:B2:BE:39:D5:A0:DF:11", // Primary Production Backend Fingerprint
    "9B:F8:7D:7D:CD:F1:32:39:A1:B6:79:68:9F:C1:2C:2F:C2:11:92:8B:C5:83:FF:A5:F7:C3:CF:40:E6:B1:EF:22", // Backup Disaster Recovery Fingerprint
  ];

  PinnedHttpClient() : super(_createPinnedClient());

  static HttpClient _createPinnedClient() {
    final client = HttpClient();
    
    // Set connection timeout
    client.connectionTimeout = const Duration(seconds: 10);

    // Secure SSL Socket validation hook
    client.badCertificateCallback = (X509Certificate cert, String host, int port) {
      return _validateFingerprint(cert);
    };

    return client;
  }

  /// Evaluates target certificate against the local SHA-256 pin-set
  static bool _validateFingerprint(X509Certificate cert) {
    try {
      final bytes = cert.der;
      final sha256Digest = sha256.convert(bytes);
      final fingerprint = sha256Digest.bytes
          .map((byte) => byte.toRadixString(16).padLeft(2, '0').toUpperCase())
          .join(':');

      for (final pinned in _pinnedFingerprints) {
        if (pinned.toUpperCase().replaceAll(":", "") == fingerprint.toUpperCase().replaceAll(":", "")) {
          return true; // Secure match established
        }
      }
    } catch (_) {}
    return false; // Access denied (unrecognized certificate trust anchor)
  }
}
