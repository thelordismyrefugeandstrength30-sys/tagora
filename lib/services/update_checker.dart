import 'dart:convert';
import 'package:flutter/material.dart';
import 'pinned_http_client.dart';

class UpdateChecker {
  static const String currentVersion = '1.0.0';
  static const String updateUrl = 'https://yourdomain.com/api/version';

  static Future<void> checkForUpdates(BuildContext context) async {
    try {
      final client = PinnedHttpClient();
      final response = await client.get(Uri.parse(updateUrl));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final latestVersion = data['latest_version'];
        final downloadUrl = data['download_url'];

        if (_isNewVersion(latestVersion, currentVersion)) {
          if (context.mounted) {
            _showUpdateDialog(context, latestVersion, downloadUrl);
          }
        }
      }
    } catch (e) {
      print("Update check failed: $e");
      // Silently fail if offline or server is down
    }
  }

  static bool _isNewVersion(String latest, String current) {
    List<int> latestParts = latest.split('.').map(int.parse).toList();
    List<int> currentParts = current.split('.').map(int.parse).toList();

    for (int i = 0; i < latestParts.length; i++) {
      if (latestParts[i] > currentParts[i]) return true;
      if (latestParts[i] < currentParts[i]) return false;
    }
    return false;
  }

  static void _showUpdateDialog(BuildContext context, String version, String url) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Available'),
        content: Text('A new version ($version) of Tagora is available. Please update for the latest features and bug fixes.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('LATER'),
          ),
          ElevatedButton(
            onPressed: () {
              // Open download URL
              // launchUrl(Uri.parse(url));
              Navigator.pop(ctx);
            },
            child: const Text('UPDATE NOW'),
          ),
        ],
      ),
    );
  }
}
