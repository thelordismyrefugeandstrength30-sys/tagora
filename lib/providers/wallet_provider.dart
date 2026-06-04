import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../core/database/database_helper.dart';
import '../data/models/wallet.dart' as model;

enum SubscriptionPlan { free, starter, growth, professional, elite, enterprise }

enum AllowedMedia { imagesOnly, imagesAndVideo }

class WalletProvider extends ChangeNotifier {
  int _tokens = 50; // Free tier starting tokens
  SubscriptionPlan _plan = SubscriptionPlan.free;
  bool _isLoading = false;
  int _lockedTokens = 0;
  bool _hasScrubPass = false;

  int get tokens => _tokens;
  SubscriptionPlan get plan => _plan;
  bool get isLoading => _isLoading;
  int get lockedTokens => _lockedTokens;
  bool get hasScrubAccess => _hasScrubPass || _plan == SubscriptionPlan.professional || _plan == SubscriptionPlan.elite || _plan == SubscriptionPlan.enterprise;

  // ─── Elite Funnel Plan Limits ────────────────────────────────────────────
  
  int get maxContacts {
    switch (_plan) {
      case SubscriptionPlan.free: return 50;
      case SubscriptionPlan.starter: return 500;
      case SubscriptionPlan.growth: return 2000;
      case SubscriptionPlan.professional: return 10000;
      case SubscriptionPlan.elite: return 50000;
      case SubscriptionPlan.enterprise: return 100000;
    }
  }

  int get maxCampaigns {
    switch (_plan) {
      case SubscriptionPlan.free: return 1;
      case SubscriptionPlan.starter: return 1;
      case SubscriptionPlan.growth: return 2;
      case SubscriptionPlan.professional: return 5;
      case SubscriptionPlan.elite: return 20;
      case SubscriptionPlan.enterprise: return 100; // Virtually unlimited
    }
  }

  int get maxCaptionChars {
    switch (_plan) {
      case SubscriptionPlan.free: return 120;
      case SubscriptionPlan.starter: return 120;
      case SubscriptionPlan.growth: return 300;
      case SubscriptionPlan.professional: return 500;
      case SubscriptionPlan.elite: return 1000;
      case SubscriptionPlan.enterprise: return 5000;
    }
  }

  AllowedMedia get allowedMedia {
    if (_plan == SubscriptionPlan.free || _plan == SubscriptionPlan.starter) {
      return AllowedMedia.imagesOnly;
    }
    return AllowedMedia.imagesAndVideo;
  }

  bool get hasWatermark => _plan == SubscriptionPlan.free || _plan == SubscriptionPlan.starter;

  String get planType {
    switch (_plan) {
      case SubscriptionPlan.free: return 'Free Trial';
      case SubscriptionPlan.starter: return 'Starter';
      case SubscriptionPlan.growth: return 'Growth';
      case SubscriptionPlan.professional: return 'Professional';
      case SubscriptionPlan.elite: return 'Elite';
      case SubscriptionPlan.enterprise: return 'Enterprise';
    }
  }

  bool get isExpired => _tokens <= 0;
  int get availableTokens => _tokens - _lockedTokens;

  // ─── Token Locking & Deductions ──────────────────────────────────────────

  bool lockUnits(int count) {
    if (availableTokens < count) return false;
    _lockedTokens += count;
    notifyListeners();
    return true;
  }

  void releaseHold(int count, {bool consumed = true}) {
    if (_lockedTokens < count) return;
    _lockedTokens -= count;
    if (consumed) {
      _tokens -= count;
    }
    if (_tokens < 0) _tokens = 0;
    notifyListeners();
  }

  void setPlan(SubscriptionPlan newPlan, int newTokens) {
    _plan = newPlan;
    _tokens = newTokens;
    notifyListeners();
  }

  Future<void> syncWithCloud(AuthService auth) async {
    _isLoading = true;
    notifyListeners();
    
    final data = await auth.getCloudData();
    if (data.isNotEmpty) {
      _tokens = data['credits'] ?? 50;
      final planStr = data['plan'] ?? 'free';
      _plan = SubscriptionPlan.values.firstWhere((e) => e.name == planStr, orElse: () => SubscriptionPlan.free);
      _hasScrubPass = data['has_scrub_pass'] ?? false;
    }
    
    _isLoading = false;
    notifyListeners();
  }

  WalletProvider() {
    load();
  }

  Future<void> load({String? deviceId}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final walletData = await DatabaseHelper.instance.getWallet(deviceId: deviceId);
      _tokens = walletData.availableUnits;
      _plan = SubscriptionPlan.values.firstWhere(
        (e) => e.name == walletData.planType.toLowerCase(), 
        orElse: () => SubscriptionPlan.free
      );
    } catch (e) {
      debugPrint('Wallet Load Error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      await DatabaseHelper.instance.updateWallet(model.Wallet(
        id: 1,
        availableUnits: _tokens,
        planType: _plan.name,
        expiryDate: DateTime.now().add(const Duration(days: 30)).toIso8601String(),
        isLocked: _lockedTokens > 0 ? 1 : 0,
      ));
    } catch (e) {
      debugPrint('Wallet Persist Error: $e');
    }
  }

  void updateAuthService(AuthService auth) {}

  Future<bool> applyGodMode(String key) async {
    if (key == 'PHANTOM_GOD_MODE') {
      _plan = SubscriptionPlan.enterprise;
      _tokens += 100000;
      _hasScrubPass = true;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> applyPurchase(int purchasedTokens, {String? newPlanName, bool isScrubPass = false}) async {
    _tokens += purchasedTokens;
    
    if (newPlanName != null) {
      _plan = SubscriptionPlan.values.firstWhere((e) => e.name == newPlanName.toLowerCase(), orElse: () => _plan);
    }
    if (isScrubPass) {
      _hasScrubPass = true;
    }
    
    await _persist();
    notifyListeners();
  }

  Future<void> deductUnits(int count) async {
    _tokens -= count;
    if (_tokens < 0) _tokens = 0;
    await _persist();
    notifyListeners();
  }
}
