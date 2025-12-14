import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:loan_app/core/utils/security_utils.dart'; 

class AuditEvent {
  final String eventType;
  final String description;
  final String userId;
  final String userRole;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  AuditEvent({
    required this.eventType,
    required this.description,
    required this.userId,
    required this.userRole,
    required this.timestamp,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'eventType': eventType,
      'description': description,
      'userId': userId,
      'userRole': userRole,
      'timestamp': timestamp.toIso8601String(),
      'metadata': metadata,
    };
  }
}

class AuditLogger {
  static final List<AuditEvent> _localLogs = [];

  static Future<void> logSecurityEvent({
    required String eventType,
    required String description,
    String? userId,
    String? userRole,
    Map<String, dynamic> metadata = const {},
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    
    String actualUserId = userId ?? 'unknown';
    String actualUserRole = userRole ?? 'unknown';
    
    if (userData != null) {
      try {
        final userMap = json.decode(userData);
        actualUserId = userMap['id'] ?? actualUserId;
        actualUserRole = userMap['role'] ?? actualUserRole;
      } catch (e) {
        // If user data is corrupted, use provided values
      }
    }
    
    final event = AuditEvent(
      eventType: eventType,
      description: description,
      userId: actualUserId,
      userRole: actualUserRole,
      timestamp: DateTime.now(),
      metadata: metadata,
    );
    
    // Add to local logs
    _localLogs.add(event);
    
    // Keep only last 1000 logs in memory
    if (_localLogs.length > 1000) {
      _localLogs.removeAt(0);
    }
    
    // Print for development
    print('🔐 SECURITY_AUDIT: $eventType - $description');
    
    // REMOVE the backend call to prevent infinite loop
    // await _sendToBackend(event);
  }

  static Future<void> logPaymentEvent({
    required String eventType,
    required String transactionId,
    required double amount,
    required String phoneNumber,
    String? loanId,
    String? userId,
    String? additionalInfo,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    
    String actualUserId = userId ?? 'unknown';
    String actualUserRole = 'unknown';
    
    if (userData != null) {
      try {
        final userMap = json.decode(userData);
        actualUserId = userMap['id'] ?? actualUserId;
        actualUserRole = userMap['role'] ?? actualUserRole;
      } catch (e) {
        // If user data is corrupted, use provided values
      }
    }
    
    final event = AuditEvent(
      eventType: eventType,
      description: 'Payment event for transaction $transactionId',
      userId: actualUserId,
      userRole: actualUserRole,
      timestamp: DateTime.now(),
      metadata: {
        'transactionId': transactionId,
        'amount': amount,
        'phoneNumber': SecurityUtils.maskPhoneNumber(phoneNumber),
        'loanId': loanId,
        'additionalInfo': additionalInfo,
      },
    );
    
    _localLogs.add(event);
    if (_localLogs.length > 1000) _localLogs.removeAt(0);
    
    print('💰 PAYMENT_AUDIT: $eventType - KSh $amount - $transactionId');
    // REMOVE the backend call
    // await _sendToBackend(event);
  }

  static Future<void> logUserAction({
    required String action,
    required String resource,
    String? targetUserId,
    Map<String, dynamic> details = const {},
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    
    String userId = 'unknown';
    String userRole = 'unknown';
    
    if (userData != null) {
      try {
        final userMap = json.decode(userData);
        userId = userMap['id'] ?? userId;
        userRole = userMap['role'] ?? userRole;
      } catch (e) {
        // If user data is corrupted, use provided values
      }
    }
    
    final event = AuditEvent(
      eventType: 'USER_ACTION',
      description: '$action performed on $resource',
      userId: userId,
      userRole: userRole,
      timestamp: DateTime.now(),
      metadata: {
        'action': action,
        'resource': resource,
        'targetUserId': targetUserId,
        'details': details,
      },
    );
    
    _localLogs.add(event);
    if (_localLogs.length > 1000) _localLogs.removeAt(0);
    
    print('👤 USER_ACTION_AUDIT: $userRole $action $resource');
    // REMOVE the backend call
    // await _sendToBackend(event);
  }

  // REMOVE or COMMENT OUT the _sendToBackend method entirely
  /*
  static Future<void> _sendToBackend(AuditEvent event) async {
    try {
      // This causes infinite recursion - remove it
      await ApiService.post('/audit/logs', data: event.toJson());
    } catch (e) {
      print('Failed to send audit log to backend: $e');
    }
  }
  */

  static List<AuditEvent> getLocalLogs() {
    return List.from(_localLogs);
  }

  static void clearLocalLogs() {
    _localLogs.clear();
  }
}