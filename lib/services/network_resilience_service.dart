import 'dart:async';
import 'dart:math';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// ─── Network Resilience Service ───────────────────────────────────────────
/// Monitors the companion WebSocket connection and automatically reconnects
/// using an exponential back-off algorithm tuned for Nigerian carrier conditions
/// (MTN/Airtel 4G tower handovers, sudden drops, 401 / 408 timeouts).
class NetworkResilienceService {
  // Singleton
  static final NetworkResilienceService _instance = NetworkResilienceService._internal();
  factory NetworkResilienceService() => _instance;
  NetworkResilienceService._internal();

  // Callbacks set by StealthCompanionService
  Future<void> Function()? _reconnectCallback;
  void Function()? _onSessionRevoked;

  // Back-off schedule: 5s → 15s → 30s → 60s → 300s (5 min), then repeat at 300s cap
  static const List<int> _backOffSeconds = [5, 15, 30, 60, 300];

  int _attemptIndex = 0;
  int _continuousFailureSeconds = 0;
  static const int _maxFailureSeconds = 30 * 60; // 30 minutes
  bool _isRecovering = false;
  Timer? _retryTimer;
  Timer? _failureTracker;

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const androidInit = AndroidInitializationSettings('@mipmap/launcher_icon');
    const iosInit = DarwinInitializationSettings();
    await _notificationsPlugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );
  }

  void configure({
    required Future<void> Function() onReconnect,
    required void Function() onSessionRevoked,
  }) {
    _reconnectCallback = onReconnect;
    _onSessionRevoked = onSessionRevoked;
  }

  /// Called by StealthCompanionService whenever the socket drops.
  void onConnectionDropped({bool sessionRevoked = false}) {
    if (sessionRevoked) {
      _cancelTimers();
      _onSessionRevoked?.call();
      _sendRevocationNotification();
      return;
    }

    if (!_isRecovering) {
      _isRecovering = true;
      _attemptIndex = 0;
      _continuousFailureSeconds = 0;
      _startFailureTracker();
      _scheduleRetry();
    }
  }

  /// Called by StealthCompanionService when reconnection succeeds.
  void onConnectionRestored() {
    _cancelTimers();
    _isRecovering = false;
    _attemptIndex = 0;
    _continuousFailureSeconds = 0;
    print('[NetworkResilience] Connection restored. Failure tracker reset.');
  }

  void _scheduleRetry() {
    final delay = _backOffSeconds[min(_attemptIndex, _backOffSeconds.length - 1)];
    print('[NetworkResilience] Retry #${_attemptIndex + 1} scheduled in ${delay}s...');

    _retryTimer?.cancel();
    _retryTimer = Timer(Duration(seconds: delay), () async {
      try {
        await _reconnectCallback?.call();
        onConnectionRestored();
      } catch (e) {
        print('[NetworkResilience] Retry failed: $e');
        _attemptIndex++;
        _scheduleRetry();
      }
    });
  }

  void _startFailureTracker() {
    _failureTracker?.cancel();
    _failureTracker = Timer.periodic(const Duration(seconds: 30), (t) {
      _continuousFailureSeconds += 30;
      if (_continuousFailureSeconds >= _maxFailureSeconds) {
        t.cancel();
        _retryTimer?.cancel();
        _isRecovering = false;
        _onSessionRevoked?.call();
        _sendRescanNotification();
      }
    });
  }

  void _cancelTimers() {
    _retryTimer?.cancel();
    _failureTracker?.cancel();
  }

  Future<void> _sendRescanNotification() async {
    await _notificationsPlugin.show(
      1001,
      '⚠️ Tagora: Re-scan Required',
      'WhatsApp companion could not reconnect for 30 minutes. Open Tagora to re-link.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'companion_channel',
          'Companion Alerts',
          channelDescription: 'Tagora companion connection alerts',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/launcher_icon',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  Future<void> _sendRevocationNotification() async {
    await _notificationsPlugin.show(
      1002,
      '🔒 Tagora: Session Revoked',
      'Your WhatsApp companion session was revoked. Please re-scan the QR code.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'companion_channel',
          'Companion Alerts',
          channelDescription: 'Tagora companion connection alerts',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/launcher_icon',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  void dispose() {
    _cancelTimers();
  }
}
