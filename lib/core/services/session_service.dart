
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:loan_app/core/utils/audit_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static final SessionService _instance = SessionService._internal();
  factory SessionService() => _instance;
  SessionService._internal();

  static const String _lastInteractionKey = 'last_user_interaction';
  static const Duration _sessionTimeout = Duration(minutes: 2);
  static const Duration _warningTimeout = Duration(minutes: 1, seconds: 45); // 15 seconds before logout
  
  Timer? _sessionTimer;
  Timer? _warningTimer;
  DateTime? _lastInteractionTime;
  bool _isWarningShown = false;
  
  // Stream controllers for session events
  final StreamController<void> _logoutStreamController = StreamController<void>.broadcast();
  final StreamController<void> _warningStreamController = StreamController<void>.broadcast();
  
  Stream<void> get onLogoutRequired => _logoutStreamController.stream;
  Stream<void> get onWarningRequired => _warningStreamController.stream;

  // Initialize session tracking
  Future<void> initialize(WidgetRef ref) async {
    await _loadLastInteraction();
    _startSessionMonitoring(ref);
  }

  // Record user interaction (call this on any user action)
  Future<void> recordUserInteraction() async {
    _lastInteractionTime = DateTime.now();
    await _saveLastInteraction();
    
    // Reset warning flag
    _isWarningShown = false;
    
    // Restart timers
    _restartTimers();
  }

  // Check if session is expired
  Future<bool> isSessionExpired() async {
    await _loadLastInteraction();
    
    if (_lastInteractionTime == null) {
      return true;
    }
    
    final timeSinceLastInteraction = DateTime.now().difference(_lastInteractionTime!);
    return timeSinceLastInteraction > _sessionTimeout;
  }

  // Check if session is about to expire (for warning)
  Future<bool> isSessionExpiringSoon() async {
    await _loadLastInteraction();
    
    if (_lastInteractionTime == null) {
      return false;
    }
    
    final timeSinceLastInteraction = DateTime.now().difference(_lastInteractionTime!);
    return timeSinceLastInteraction > _warningTimeout && !_isWarningShown;
  }

  // Force logout
  Future<void> forceLogout(WidgetRef ref) async {
    await AuditLogger.logSecurityEvent(
      eventType: 'SESSION_TIMEOUT',
      description: 'User session expired due to inactivity',
    );
    
    // Clear timers
    _clearTimers();
    
    // Trigger logout
    _logoutStreamController.add(null);
    
    // Call auth provider logout
    await ref.read(authProvider.notifier).logout();
  }

  // Show warning
  void showWarning() {
    _isWarningShown = true;
    _warningStreamController.add(null);
  }

  // Private methods
  Future<void> _loadLastInteraction() async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getInt(_lastInteractionKey);
    
    if (timestamp != null) {
      _lastInteractionTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
    } else {
      _lastInteractionTime = DateTime.now();
      await _saveLastInteraction();
    }
  }

  Future<void> _saveLastInteraction() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _lastInteractionKey, 
      _lastInteractionTime?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch
    );
  }

  void _startSessionMonitoring(WidgetRef ref) {
    // Check every 5 seconds
    _sessionTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (await isSessionExpired()) {
        await forceLogout(ref);
      } else if (await isSessionExpiringSoon()) {
        showWarning();
      }
    });
  }

  void _restartTimers() {
    _clearTimers();
    // Timers will be restarted on next periodic check
  }

  void _clearTimers() {
    _sessionTimer?.cancel();
    _warningTimer?.cancel();
    _sessionTimer = null;
    _warningTimer = null;
  }

  // Cleanup
  void dispose() {
    _clearTimers();
    _logoutStreamController.close();
    _warningStreamController.close();
  }
}

// Provider for session service
final sessionServiceProvider = Provider<SessionService>((ref) {
  return SessionService();
});
