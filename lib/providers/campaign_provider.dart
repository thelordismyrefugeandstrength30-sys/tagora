import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../core/database/database_helper.dart';
import '../services/media_vault_service.dart';
import '../services/vcf_engine.dart';
import '../services/scheduler_service.dart';
import '../services/phone_normalizer.dart';
import '../services/csv_stream_service.dart';
import '../data/models/campaign.dart';
import '../data/models/lead.dart';

class CampaignProvider extends ChangeNotifier {
  Campaign? _activeCampaign;
  Campaign? _draftCampaign;
  List<Campaign> _allCampaigns = [];
  List<Map<String, dynamic>> _savedLists = [];
  bool _isLoading = false;
  bool _isProcessing = false;
  String _processingStatus = '';
  double _processingProgress = 0.0;
  bool _wasTruncated = false;
  String? _captionTemplate;

  Campaign? get activeCampaign => _activeCampaign;
  Campaign? get draftCampaign => _draftCampaign;
  List<Campaign> get allCampaigns => _allCampaigns;
  List<Map<String, dynamic>> get savedLists => _savedLists;
  bool get isLoading => _isLoading;
  bool get isProcessing => _isProcessing;
  String get processingStatus => _processingStatus;
  double get processingProgress => _processingProgress;
  bool get wasTruncated => _wasTruncated;
  String? get captionTemplate => _captionTemplate;

  Future<void> loadState() async {
    _isLoading = true;
    notifyListeners();

    _activeCampaign = await DatabaseHelper.instance.getActiveCampaign();
    _draftCampaign = await DatabaseHelper.instance.getDraftCampaign();
    await refreshCampaigns();
    await loadSavedLists();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadSavedLists() async {
    _savedLists = await DatabaseHelper.instance.getContactLists();
    notifyListeners();
  }

  Future<void> refreshCampaigns() async {
    _allCampaigns = await DatabaseHelper.instance.getAllCampaigns();
    notifyListeners();
  }

  // ─── Campaign Blueprint Management (Wizard v4) ──────────────────────────────

  Future<void> startNewDraft() async {
    _draftCampaign = Campaign(
      name: '',
      markerCode: '',
      status: 'draft',
    );
    _draftCampaign = await DatabaseHelper.instance.createCampaign(_draftCampaign!);
    notifyListeners();
  }

  Future<void> updateDraftStep1(String name) async {
    if (_draftCampaign == null) return;
    _draftCampaign = _draftCampaign!.copyWith(name: name);
    await DatabaseHelper.instance.updateCampaign(_draftCampaign!);
    notifyListeners();
  }

  Future<void> updateDraftStep2(String marker, String type,
      {String? scheduledTime, int? dripIntervalMinutes}) async {
    if (_draftCampaign == null) return;
    _draftCampaign = _draftCampaign!.copyWith(
      markerCode: marker,
      campaignType: type,
      scheduledTime: scheduledTime,
      dripIntervalMinutes: dripIntervalMinutes,
    );
    await DatabaseHelper.instance.updateCampaign(_draftCampaign!);
    notifyListeners();
  }

  Future<void> updateDraftStep3(String csvPath, String prefix) async {
    if (_draftCampaign == null) return;
    _draftCampaign = _draftCampaign!.copyWith(csvPath: csvPath, globalPrefix: prefix);
    await DatabaseHelper.instance.updateCampaign(_draftCampaign!);
    notifyListeners();
  }

  Future<void> updateDraftMedia(String mediaPath) async {
    if (_draftCampaign == null) return;
    
    _isProcessing = true;
    _processingStatus = 'System: Clamping media to internal vault...';
    notifyListeners();

    try {
      final vaultPath = await MediaVaultService().vaultFile(mediaPath);
      _draftCampaign = _draftCampaign!.copyWith(
        mediaPath: mediaPath,
        vaultMediaPath: vaultPath,
      );
      await DatabaseHelper.instance.updateCampaign(_draftCampaign!);
    } catch (e) {
      _processingStatus = 'Vault Failure: $e';
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  Future<void> updateDraftConfig(Map<String, dynamic> config) async {
    if (_draftCampaign == null) return;
    _draftCampaign = _draftCampaign!.copyWith(configJson: jsonEncode(config));
    await DatabaseHelper.instance.updateCampaign(_draftCampaign!);
    notifyListeners();
  }

  // ─── Streamed Lead Processing (Immortal Tier) ──────────────────────────────

  Future<void> processLeads() async {
    if (_draftCampaign == null || _draftCampaign!.csvPath == null) return;

    _isProcessing = true;
    _processingStatus = 'Initializing Stream Processor...';
    _processingProgress = 0.0;
    _wasTruncated = false;
    notifyListeners();

    try {
      await DatabaseHelper.instance.clearLeadsForCampaign(_draftCampaign!.id!);
      
      int totalCount = 0;
      await CsvStreamService.processLargeCsv(
        filePath: _draftCampaign!.csvPath!,
        campaignId: _draftCampaign!.id!,
        defaultPrefix: _draftCampaign!.globalPrefix,
        onBatch: (batch, progress) async {
          // Enforcement: Subscription Plan Limit
          final limit = maxContacts;
          if (totalCount >= limit) {
            _wasTruncated = true;
            return; // Stop processing more leads
          }
          
          final spaceLeft = limit - totalCount;
          final batchToUse = batch.length > spaceLeft ? batch.sublist(0, spaceLeft) : batch;
          if (batch.length > spaceLeft) _wasTruncated = true;

          await DatabaseHelper.instance.createLeadsBatch(batchToUse);
          totalCount += batchToUse.length;
          _processingStatus = 'Ingesting: $totalCount leads identified...';
          _processingProgress = progress;
          notifyListeners();
        },
      );

      _draftCampaign = _draftCampaign!.copyWith(totalLeads: totalCount);
      await DatabaseHelper.instance.updateCampaign(_draftCampaign!);

      _processingStatus = 'System: Injection complete ($totalCount leads).';
      _isProcessing = false;
      _processingProgress = 1.0;
      notifyListeners();
    } catch (e) {
      _processingStatus = 'Processor Error: $e';
      _isProcessing = false;
      notifyListeners();
    }
  }

  // ─── Phantom Injection Payload ────────────────────────────────────────────────────────

  Future<List<Lead>?> getLeadsForInjection() async {
    if (_draftCampaign == null) return null;
    
    _isProcessing = true;
    _processingStatus = 'Compiling JSON Payload...';
    notifyListeners();

    try {
      final leads = await DatabaseHelper.instance.getLeadsForCampaign(_draftCampaign!.id!);
      
      _processingStatus = leads.isNotEmpty ? '✓ System Injection Ready' : 'Payload Empty';
      _isProcessing = false;
      notifyListeners();
      return leads;
    } catch (e) {
      _processingStatus = 'Payload Error: $e';
      _isProcessing = false;
      notifyListeners();
      return null;
    }
  }

  // ─── Blueprint Finalisation ──────────────────────────────────────────────────

  Future<bool> finalizeCampaign() async {
    if (_draftCampaign == null) return false;

    final mediaPath = _draftCampaign!.vaultMediaPath ?? _draftCampaign!.mediaPath;
    if (mediaPath == null || !File(mediaPath).existsSync()) return false;

    if (_draftCampaign!.campaignType == 'scheduled' && _draftCampaign!.scheduledTime != null) {
      final scheduledDate = DateTime.parse(_draftCampaign!.scheduledTime!);
      await SchedulerService.scheduleCampaign(_draftCampaign!.id!, scheduledDate);
    }

    _draftCampaign = _draftCampaign!.copyWith(status: 'ready');
    await DatabaseHelper.instance.updateCampaign(_draftCampaign!);
    _activeCampaign = _draftCampaign;
    _draftCampaign = null;
    await refreshCampaigns();
    return true;
  }

  // ─── Lifecycle Control ───────────────────────────────────────────────────────

  Future<void> archiveCampaign(int campaignId) async {
    await DatabaseHelper.instance.archiveCampaign(campaignId);
    if (_activeCampaign?.id == campaignId) _activeCampaign = null;
    await refreshCampaigns();
  }

  Future<void> deleteCampaign(int campaignId) async {
    await DatabaseHelper.instance.deleteCampaign(campaignId);
    if (_activeCampaign?.id == campaignId) _activeCampaign = null;
    if (_draftCampaign?.id == campaignId) _draftCampaign = null;
    await refreshCampaigns();
  }

  // Helper getters for plan limits (will be injected/set by WalletProvider)
  int maxContacts = 500;
  void updateLimits(int contactLimit) {
    maxContacts = contactLimit;
  }

  // ─── Saved Lists Integrations ──────────────────────────────────────────────

  Future<void> saveCurrentListAsGlobal(String listName) async {
    if (_draftCampaign == null) return;
    try {
      final leads = await DatabaseHelper.instance.getLeadsForCampaign(_draftCampaign!.id!);
      if (leads.isEmpty) return;

      final listId = await DatabaseHelper.instance.createContactList(
        listName, 
        _draftCampaign!.markerCode, 
        _draftCampaign!.globalPrefix
      );
      await DatabaseHelper.instance.saveLeadsForList(listId, leads);
      await loadSavedLists();
    } catch (e) {
      debugPrint('[!] Failed to save current list globally: $e');
    }
  }

  Future<bool> loadLeadsFromSavedList(int listId, String prefix) async {
    if (_draftCampaign == null) return false;
    _isProcessing = true;
    _processingStatus = 'Importing Saved Lead List...';
    _processingProgress = 0.1;
    notifyListeners();

    try {
      await DatabaseHelper.instance.clearLeadsForCampaign(_draftCampaign!.id!);
      final leads = await DatabaseHelper.instance.getLeadsForList(listId, _draftCampaign!.id!);
      
      if (leads.isNotEmpty) {
        // Enforce plan limit
        final limit = maxContacts;
        List<Lead> leadsToUse = leads;
        if (leads.length > limit) {
          leadsToUse = leads.sublist(0, limit);
          _wasTruncated = true;
        } else {
          _wasTruncated = false;
        }

        await DatabaseHelper.instance.createLeadsBatch(leadsToUse);
        
        _draftCampaign = _draftCampaign!.copyWith(
          totalLeads: leadsToUse.length, 
          globalPrefix: prefix
        );
        await DatabaseHelper.instance.updateCampaign(_draftCampaign!);
        
        _processingStatus = '✓ Imported ${leadsToUse.length} leads successfully.';
        _processingProgress = 1.0;
        _isProcessing = false;
        notifyListeners();
        return true;
      }
      _isProcessing = false;
      notifyListeners();
      return false;
    } catch (e) {
      _processingStatus = 'Import Error: $e';
      _isProcessing = false;
      notifyListeners();
      return false;
    }
  }
  
  void updateCaptionTemplate(String text) {
    _captionTemplate = text;
    notifyListeners();
  }
}
