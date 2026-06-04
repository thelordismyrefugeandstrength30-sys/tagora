import 'dart:async';
import 'dart:math';
import 'package:flutter_accessibility_service/flutter_accessibility_service.dart';
import 'package:flutter_accessibility_service/accessibility_event.dart';

import '../../core/database/database_helper.dart';
import '../../data/models/campaign.dart';

class AccessibilityAutomationService {
  static final AccessibilityAutomationService _instance = AccessibilityAutomationService._internal();
  factory AccessibilityAutomationService() => _instance;
  AccessibilityAutomationService._internal();

  bool _isRunning = false;
  int _postsSinceCooldown = 0;
  final Random _random = Random();
  StreamSubscription<AccessibilityEvent>? _subscription;
  
  Campaign? _currentCampaign;

  Future<void> startCampaign(int campaignId) async {
    final hasPermission = await FlutterAccessibilityService.isAccessibilityPermissionEnabled();
    if (!hasPermission) {
      await FlutterAccessibilityService.requestAccessibilityPermission();
      return;
    }

    _currentCampaign = await DatabaseHelper.instance.getCampaign(campaignId);
    if (_currentCampaign == null) return;

    _isRunning = true;
    _postsSinceCooldown = 0;
    
    // Resume logic:
    print("Resuming campaign from index: ${_currentCampaign!.lastMentionedIndex}");

    _subscription = FlutterAccessibilityService.accessStream.listen((event) {
      if (!_isRunning) return;
      _handleEvent(event);
    });
    
    _startPostingCycle();
  }

  void stopCampaign() {
    _isRunning = false;
    _subscription?.cancel();
  }

  Future<void> _startPostingCycle() async {
    if (!_isRunning) return;

    if (_postsSinceCooldown >= 500) { // Turbo Speed Optimization
      await _triggerCooldown();
      _postsSinceCooldown = 0;
    }

    try {
      // 0. Fuel Check
      final wallet = await DatabaseHelper.instance.getWallet();
      if (wallet.availableUnits < 5 || wallet.isExpired) {
        print("Out of fuel or expired. Stopping automation.");
        stopCampaign();
        return;
      }

      // 1. Select Media
      await _selectMedia();
      
      // 2. Search & Select 5 Leads
      await _searchAndSelectLeads();
      
      // 3. Send & Deduct
      await _send();
      await DatabaseHelper.instance.deductUnits(5); // 1 post = 5 mentions = 5 units

      // 4. Update Resume State
      _currentCampaign = Campaign(
        id: _currentCampaign!.id,
        name: _currentCampaign!.name,
        markerCode: _currentCampaign!.markerCode,
        lastMentionedIndex: _currentCampaign!.lastMentionedIndex + 5,
        status: _currentCampaign!.status,
        mediaPath: _currentCampaign!.mediaPath,
      );
      await DatabaseHelper.instance.updateCampaign(_currentCampaign!);
      
      _postsSinceCooldown++;

      // Wait briefly before next batch
      await Future.delayed(const Duration(seconds: 2));
      _startPostingCycle();

    } catch (e) {
      print("Error in posting cycle: $e");
    }
  }

  Future<void> _triggerCooldown() async {
    // Turbo Speed: Randomized 30-70 second cooldown
    final cooldownSeconds = 30 + _random.nextInt(41);
    print("Rate limit reached. Cooling down for $cooldownSeconds seconds...");
    await Future.delayed(Duration(seconds: cooldownSeconds));
  }

  Future<void> _selectMedia() async {
    // In reality, this requires interacting with intent or accessibility nodes
    // Using global actions to navigate or intent to share media
    print("Selecting media at path: ${_currentCampaign?.mediaPath}");
    await Future.delayed(const Duration(seconds: 1));
  }

  Future<void> _searchAndSelectLeads() async {
    final marker = _currentCampaign!.markerCode;
    
    // Simulate tapping "Search" button
    print("Tapping Search (Dynamic Node Detection)");
    await Future.delayed(const Duration(milliseconds: 500));

    // Human Jitter - typing marker character by character
    print("Typing marker code: $marker");
    for (int i = 0; i < marker.length; i++) {
      // Turbo Speed: Search Jitter typing delay 50-100ms
      final delayMs = 50 + _random.nextInt(51); 
      await Future.delayed(Duration(milliseconds: delayMs));
      print("Typed: ${marker[i]}");
    }

    // Select 5 matches
    print("Multi-selecting 5 leads...");
    // Turbo Speed: Click velocity 150ms between contact selections
    for (int i = 0; i < 5; i++) {
      await Future.delayed(const Duration(milliseconds: 150));
    }
  }

  Future<void> _send() async {
    // Simulate tapping "Send" button
    print("Tapping Send (Dynamic Node Detection)");
    await Future.delayed(const Duration(milliseconds: 500));
  }

  void _handleEvent(AccessibilityEvent event) {
    // Handle dynamic node detection based on 'Content Description' and 'ID'
    // To identify "Search" and "Send" buttons across com.whatsapp and com.whatsapp.w4b
    if (event.packageName == 'com.whatsapp' || event.packageName == 'com.whatsapp.w4b') {
       // Node observation logic
    }
  }
}
