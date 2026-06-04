import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../core/database/database_helper.dart';
import '../data/models/lead.dart';
import 'phone_normalizer.dart';
import 'stealth_companion_service.dart';
import 'notification_service.dart';

/// ─── Contact Scrub Service ────────────────────────────────────────────────
/// Full implementation of the WhatsApp number validation engine.
/// Parses CSV/raw text, normalises numbers, checks registration via the
/// native companion channel, and stores verified results in contact_lists.
class ContactScrubService extends ChangeNotifier {
  static final ContactScrubService instance = ContactScrubService._();
  ContactScrubService._();

  static const MethodChannel _channel = MethodChannel('tagora/security');

  static Future<bool> launchPurgeIntent(String markerCode) async {
    try {
      final bool? success = await _channel.invokeMethod<bool>('deleteContactsLocal', {
        'markerCode': markerCode,
      });
      return success ?? false;
    } on PlatformException catch (e) {
      debugPrint('Error purging contacts: $e');
      return false;
    }
  }

  bool _isScrubbing = false;
  int _total = 0;
  int _processed = 0;
  int _verified = 0;
  String _statusMessage = 'Ready';
  String _currentScrubbingNumber = '';
  Duration _estimatedTimeRemaining = Duration.zero;
  List<ScrubResult> _results = [];

  bool get isScrubbing => _isScrubbing;
  int get total => _total;
  int get processed => _processed;
  int get verified => _verified;
  double get progress => _total == 0 ? 0.0 : _processed / _total;
  String get statusMessage => _statusMessage;
  String get currentScrubbingNumber => _currentScrubbingNumber;
  Duration get estimatedTimeRemaining => _estimatedTimeRemaining;
  List<ScrubResult> get results => List.unmodifiable(_results);

  // ─── Phase 1: Parse CSV / raw text into normalised phone numbers ──────────

  static List<String> _parseRawIsolate(String raw) {
    // Accept CSV, line-separated, semi-colon, or tab-delimited input
    final lines = raw
        .split(RegExp(r'[\n\r,;\t]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final numbers = <String>[];
    for (final line in lines) {
      // Extract the last token that looks like a phone number
      final parts = line.split(RegExp(r'\s+'));
      for (final part in parts.reversed) {
        final cleaned = part.replaceAll(RegExp(r'[^0-9+]'), '');
        if (cleaned.length >= 7) {
          final normalised = PhoneNormalizer.normalize(cleaned, '+234');
          if (normalised.isNotEmpty) {
            numbers.add(normalised);
            break;
          }
        }
      }
    }
    return numbers.toSet().toList(); // deduplicate
  }

  Future<List<String>> parseRawAsync(String raw) async {
    return await compute(_parseRawIsolate, raw);
  }

  // ─── Phase 2: Scrub against WhatsApp via companion ────────────────────────

  /// Main entry point. Pass [rawInput] (CSV text) and a [listName].
  Future<ScrubReport> scrubLeads({
    required String rawInput,
    required String listName,
    String markerCode = '',
  }) async {
    _isScrubbing = true;
    _results = [];
    _statusMessage = 'Parsing contacts...';
    notifyListeners();

    final numbers = await parseRawAsync(rawInput);
    _total = numbers.length;
    _processed = 0;
    _verified = 0;

    if (_total == 0) {
      _isScrubbing = false;
      _statusMessage = 'No valid numbers found in input.';
      notifyListeners();
      return ScrubReport(
        listName: listName,
        total: 0,
        verified: 0,
        results: [],
      );
    }

    _statusMessage = 'Validating $_total numbers via WhatsApp Companion...';
    notifyListeners();

    // Check companion is linked
    final companion = StealthCompanionService.instance;
    if (!companion.isSessionLinked) {
      _isScrubbing = false;
      _statusMessage = 'Companion not linked. Please link WhatsApp first.';
      notifyListeners();
      return ScrubReport(
        listName: listName,
        total: _total,
        verified: 0,
        results: [],
      );
    }

    // Process in micro-batches of 10 to avoid overloading the companion socket
    final startTime = DateTime.now();

    for (int i = 0; i < numbers.length; i += 10) {
      if (!_isScrubbing) break; // Allow cancellation
      final batch = numbers.skip(i).take(10).toList();
      for (final number in batch) {
        if (!_isScrubbing) break;
        _currentScrubbingNumber = number;
        notifyListeners();

        final isOnWA = await _checkRegistration(number);
        final result = ScrubResult(
          phoneNumber: number,
          isOnWhatsApp: isOnWA,
          batchGroup: _verified ~/ 5,
        );
        _results.add(result);
        _processed++;
        if (isOnWA) _verified++;

        // Calculate estimated time remaining
        final elapsed = DateTime.now().difference(startTime);
        if (_processed > 0) {
          final avgTimePerNumber = elapsed.inMilliseconds / _processed;
          final remaining = _total - _processed;
          _estimatedTimeRemaining = Duration(milliseconds: (avgTimePerNumber * remaining).round());
        }

        _statusMessage = 'Checked $_processed / $_total — $_verified on WhatsApp';
        if (_processed % 10 == 0 || _processed == _total) {
          NotificationService.instance.showProgressNotification(
            id: 2,
            title: 'Tagora Scrub Active',
            body: 'Scrubbing... $_verified verified so far',
            progress: _processed,
            maxProgress: _total,
          );
        }
        notifyListeners();
      }
      // Small delay between batches to respect rate limits
      if (_isScrubbing) {
        await Future.delayed(const Duration(milliseconds: 300)); // reduced delay for fast feel
      }
    }

    // ─── Phase 3: Persist results to local DB ─────────────────────────────
    _statusMessage = 'Saving verified contacts to CRM...';
    notifyListeners();

    final mc = markerCode.isNotEmpty
        ? markerCode
        : 'SC${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

    final listId = await DatabaseHelper.instance.createContactList(
      listName,
      mc,
      '+234',
    );

    // Build Lead objects for verified numbers only
    final verifiedLeads = _results
        .where((r) => r.isOnWhatsApp)
        .map((r) => Lead(
              campaignId: 0,
              originalName: r.phoneNumber,
              phoneNumber: r.phoneNumber,
              batchGroup: r.batchGroup,
            ))
        .toList();

    await DatabaseHelper.instance.saveLeadsForList(listId, verifiedLeads);

    _statusMessage =
        '✓ Scrub complete — $_verified / $_total contacts are on WhatsApp.';
    notifyListeners();
    NotificationService.instance.cancel(2);

    return ScrubReport(
      listName: listName,
      total: _total,
      verified: _verified,
      results: _results,
    );
  }

  /// Checks whether a phone number is registered on WhatsApp via the native
  /// companion socket. Uses an optimised lightweight query mechanism.
  Future<bool> _checkRegistration(String phoneNumber) async {
    try {
      return await StealthCompanionService.instance
          .checkNumberRegistered(phoneNumber);
    } catch (_) {
      // Default to false on any error
      return false;
    }
  }

  void cancelScrub() {
    _isScrubbing = false;
    _statusMessage = 'Scrub cancelled.';
    notifyListeners();
  }
}

// ─── Data Models ───────────────────────────────────────────────────────────

class ScrubResult {
  final String phoneNumber;
  final bool isOnWhatsApp;
  final int batchGroup;

  const ScrubResult({
    required this.phoneNumber,
    required this.isOnWhatsApp,
    required this.batchGroup,
  });
}

class ScrubReport {
  final String listName;
  final int total;
  final int verified;
  final List<ScrubResult> results;

  const ScrubReport({
    required this.listName,
    required this.total,
    required this.verified,
    required this.results,
  });

  double get successRate => total == 0 ? 0 : verified / total;
}
