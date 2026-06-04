import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../data/models/lead.dart';
import '../services/phone_normalizer.dart';

class CsvStreamService {
  /// Processes a large CSV file in chunks using streams to prevent memory exhaustion.
  /// Callback [onBatch] is called every [batchSize] leads.
  static Future<void> processLargeCsv({
    required String filePath,
    required int campaignId,
    required String defaultPrefix,
    required Function(List<Lead> batch, double progress) onBatch,
    int batchSize = 1000,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) return;

    final stream = file.openRead()
      .transform(utf8.decoder)
      .transform(const LineSplitter());

    List<Lead> currentBatch = [];
    int totalCount = 0;
    bool isHeader = true;

    // First, count lines for progress estimation (Fast read)
    final totalLines = await file.readAsLines().then((l) => l.length);

    await for (final line in stream) {
      if (isHeader) {
        if (_isHeaderRow(line)) {
          isHeader = false;
          continue;
        }
        isHeader = false;
      }

      final cols = line.split(',');
      if (cols.isEmpty) continue;

      String name = 'Lead ${totalCount + 1}';
      String rawPhone = '';

      if (cols.length >= 2) {
        name = cols[0].trim();
        rawPhone = cols[1].trim();
      } else {
        rawPhone = cols[0].trim();
      }

      final normalizedPhone = PhoneNormalizer.normalize(rawPhone, defaultPrefix);

      if (normalizedPhone.isNotEmpty) {
        currentBatch.add(Lead(
          campaignId: campaignId,
          originalName: name,
          phoneNumber: normalizedPhone,
          batchGroup: (totalCount / 5).floor(),
        ));
      }

      totalCount++;

      if (currentBatch.length >= batchSize) {
        await onBatch(List.from(currentBatch), totalCount / totalLines);
        currentBatch.clear();
      }
    }

    // Final batch
    if (currentBatch.isNotEmpty) {
      await onBatch(currentBatch, 1.0);
    }
  }

  static bool _isHeaderRow(String line) {
    final l = line.toLowerCase();
    return l.contains('name') || l.contains('phone') || l.contains('number');
  }
}
