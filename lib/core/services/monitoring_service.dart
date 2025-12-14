import 'dart:async'; // ADD THIS IMPORT
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:loan_app/shared/services/api_service.dart';

class MonitoringService {
  static final MonitoringService _instance = MonitoringService._internal();
  factory MonitoringService() => _instance;
  MonitoringService._internal();

  // Initialize monitoring - now just sets up basic error handling
  static Future<void> initialize() async {
    // Configure basic error tracking for debug mode
    if (kDebugMode) {
      FlutterError.onError = (errorDetails) {
        // Log to console in debug mode
        debugPrint('🚨 FLUTTER ERROR: ${errorDetails.exception}');
        debugPrint('📋 STACK TRACE: ${errorDetails.stack}');
        
        // Optionally send to your backend in production
        // _sendErrorToBackend(errorDetails.exception, errorDetails.stack);
      };
    }
  }

  // Track custom events to YOUR backend
  static Future<void> trackEvent(String eventName, {Map<String, dynamic>? parameters}) async {
    try {
      // Send event to your custom backend
      await ApiService.post('/analytics/events', data: {
        'event_name': eventName,
        'parameters': parameters ?? {},
        'timestamp': DateTime.now().toIso8601String(),
        'platform': _getPlatform(),
      });
      
      // Also log to console in debug mode
      if (kDebugMode) {
        debugPrint('📊 EVENT: $eventName - $parameters');
      }
    } catch (e) {
      // Silently fail for analytics - don't break the app
      if (kDebugMode) {
        debugPrint('⚠️ Analytics error: $e');
      }
    }
  }

  // Track screen views to YOUR backend
  static Future<void> trackScreenView(String screenName) async {
    await trackEvent(
      'screen_view',
      parameters: {
        'screen_name': screenName,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // Track errors and exceptions to YOUR backend
  static Future<void> trackError(dynamic error, StackTrace stackTrace, {String? context}) async {
    try {
      await ApiService.post('/errors/report', data: {
        'error': error.toString(),
        'stack_trace': stackTrace.toString(),
        'context': context,
        'timestamp': DateTime.now().toIso8601String(),
        'platform': _getPlatform(),
        'app_version': await _getAppVersion(),
      });
      
      // Log to console in debug mode
      if (kDebugMode) {
        debugPrint('🚨 ERROR: $error');
        debugPrint('📋 CONTEXT: $context');
      }
    } catch (e) {
      // Silently fail for error reporting - don't break the app
      if (kDebugMode) {
        debugPrint('⚠️ Error reporting failed: $e');
      }
    }
  }

  // Track performance metrics to YOUR backend
  static Future<void> trackPerformance(String metricName, Duration duration) async {
    await trackEvent(
      'performance_metric',
      parameters: {
        'metric_name': metricName,
        'duration_ms': duration.inMilliseconds,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // Set user properties for segmentation in YOUR backend
  static Future<void> setUserProperties({
    String? userRole,
    String? subscriptionTier,
    bool? hasActiveLoan,
    String? userId,
  }) async {
    await trackEvent(
      'user_properties_updated',
      parameters: {
        'user_id': userId,
        'user_role': userRole,
        'subscription_tier': subscriptionTier,
        'has_active_loan': hasActiveLoan,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // Check app health and send to YOUR backend
  static Future<void> checkAppHealth() async {
    final packageInfo = await PackageInfo.fromPlatform();
    
    final healthMetrics = {
      'version': packageInfo.version,
      'build_number': packageInfo.buildNumber,
      'app_name': packageInfo.appName,
      'timestamp': DateTime.now().toIso8601String(),
      'platform': _getPlatform(),
    };

    await trackEvent('app_health_check', parameters: healthMetrics);
  }

  // Business-specific analytics for loan app
  static Future<void> trackLoanApplication({
    required String loanId,
    required double amount,
    required String status,
    String? userId,
  }) async {
    await trackEvent(
      'loan_application',
      parameters: {
        'loan_id': loanId,
        'amount': amount,
        'status': status,
        'user_id': userId,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  static Future<void> trackPayment({
    required String transactionId,
    required double amount,
    required String status,
    required String paymentMethod,
    String? userId,
  }) async {
    await trackEvent(
      'payment_processed',
      parameters: {
        'transaction_id': transactionId,
        'amount': amount,
        'status': status,
        'payment_method': paymentMethod,
        'user_id': userId,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // Utility methods
  static String _getPlatform() {
    return '${defaultTargetPlatform.name}';
  }

  static Future<String> _getAppVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return '${packageInfo.version} (${packageInfo.buildNumber})';
  }

  // Optional: Batch events for better performance
  static final List<Map<String, dynamic>> _eventQueue = [];
  static Timer? _batchTimer;

  static void trackEventBatch(String eventName, {Map<String, dynamic>? parameters}) {
    _eventQueue.add({
      'event_name': eventName,
      'parameters': parameters ?? {},
      'timestamp': DateTime.now().toIso8601String(),
    });

    // Send batch every 30 seconds or when queue reaches 10 events
    _batchTimer?.cancel();
    _batchTimer = Timer(const Duration(seconds: 30), _flushEventBatch);
    
    if (_eventQueue.length >= 10) {
      _flushEventBatch();
    }
  }

  static Future<void> _flushEventBatch() async {
    if (_eventQueue.isEmpty) return;
    
    final eventsToSend = List<Map<String, dynamic>>.from(_eventQueue);
    _eventQueue.clear();
    
    try {
      await ApiService.post('/analytics/events/batch', data: {
        'events': eventsToSend,
        'batch_timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      // Re-add events to queue if batch fails
      _eventQueue.addAll(eventsToSend);
      if (kDebugMode) {
        debugPrint('⚠️ Batch analytics failed: $e');
      }
    }
  }
}