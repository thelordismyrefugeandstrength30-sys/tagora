import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class MediaVaultService {
  static final MediaVaultService _instance = MediaVaultService._internal();
  factory MediaVaultService() => _instance;
  MediaVaultService._internal();

  /// Clones a file from the user's external gallery into the app's internal vault.
  /// This prevents 'File Not Found' errors if the user deletes the original file.
  Future<String> vaultFile(String originalPath) async {
    final originalFile = File(originalPath);
    if (!await originalFile.exists()) {
      throw Exception('Original media file not found.');
    }

    final appDir = await getApplicationSupportDirectory();
    final vaultDir = Directory(p.join(appDir.path, 'media_vault'));
    
    if (!await vaultDir.exists()) {
      await vaultDir.create(recursive: true);
    }

    final extension = p.extension(originalPath);
    final filename = 'media_${DateTime.now().millisecondsSinceEpoch}$extension';
    final vaultPath = p.join(vaultDir.path, filename);

    // Copy file to vault
    await originalFile.copy(vaultPath);
    
    return vaultPath;
  }

  Future<void> deleteVaultedFile(String vaultPath) async {
    final file = File(vaultPath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Clears unused vault files (maintenance)
  Future<void> clearVault() async {
    final appDir = await getApplicationSupportDirectory();
    final vaultDir = Directory(p.join(appDir.path, 'media_vault'));
    if (await vaultDir.exists()) {
      await vaultDir.delete(recursive: true);
    }
  }
}
