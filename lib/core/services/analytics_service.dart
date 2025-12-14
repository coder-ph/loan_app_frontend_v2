import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:loan_app/shared/services/api_service.dart';

class AnalyticsService {
  static Future<void> initialize() async {
    // No initialization needed for custom backend analytics
    // You could add any setup for your analytics system here
    if (kDebugMode) {
      debugPrint('📊 Analytics Service Initialized');
    }
  }

  // Screen tracking - send to YOUR backend
  static Future<void> logScreenView(String screenName) async {
    await _sendAnalyticsEvent(
      eventName: 'screen_view',
      parameters: {
        'screen_name': screenName,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // User actions - loan application flow
  static Future<void> logLoanApplicationStarted() async {
    await _sendAnalyticsEvent(
      eventName: 'loan_application_started',
      parameters: {
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  static Future<void> logLoanApplicationCompleted(double amount) async {
    await _sendAnalyticsEvent(
      eventName: 'loan_application_completed',
      parameters: {
        'amount': amount,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  static Future<void> logLoanApplicationStep(String step, {int? stepNumber}) async {
    await _sendAnalyticsEvent(
      eventName: 'loan_application_step',
      parameters: {
        'step': step,
        'step_number': stepNumber,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // Payment tracking
  static Future<void> logPaymentMade(double amount, String method) async {
    await _sendAnalyticsEvent(
      eventName: 'payment_made',
      parameters: {
        'amount': amount,
        'payment_method': method,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  static Future<void> logPaymentFailed(double amount, String method, String reason) async {
    await _sendAnalyticsEvent(
      eventName: 'payment_failed',
      parameters: {
        'amount': amount,
        'payment_method': method,
        'failure_reason': reason,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // Authentication events
  static Future<void> logUserSignUp(String method) async {
    await _sendAnalyticsEvent(
      eventName: 'sign_up',
      parameters: {
        'method': method,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  static Future<void> logUserLogin() async {
    await _sendAnalyticsEvent(
      eventName: 'login',
      parameters: {
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  static Future<void> logUserLogout() async {
    await _sendAnalyticsEvent(
      eventName: 'logout',
      parameters: {
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // Error tracking - send to YOUR backend
  static Future<void> recordError(dynamic error, StackTrace stackTrace, {String? context}) async {
    try {
      await ApiService.post('/analytics/errors', data: {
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
        if (context != null) debugPrint('📋 CONTEXT: $context');
      }
    } catch (e) {
      // Silently fail for error reporting
      if (kDebugMode) {
        debugPrint('⚠️ Error reporting failed: $e');
      }
    }
  }

  // Custom events - generic method
  static Future<void> logCustomEvent(String eventName, Map<String, dynamic> parameters) async {
    await _sendAnalyticsEvent(
      eventName: eventName,
      parameters: {
        ...parameters,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // App lifecycle events
  static Future<void> logAppOpened() async {
    final packageInfo = await PackageInfo.fromPlatform();
    await _sendAnalyticsEvent(
      eventName: 'app_opened',
      parameters: {
        'version': packageInfo.version,
        'build_number': packageInfo.buildNumber,
        'platform': _getPlatform(),
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  static Future<void> logAppBackgrounded() async {
    await _sendAnalyticsEvent(
      eventName: 'app_backgrounded',
      parameters: {
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // User properties - store in YOUR backend
  static Future<void> setUserProperties({
    String? userId,
    String? userRole,
    bool? hasActiveLoans,
    String? subscriptionTier,
  }) async {
    await _sendAnalyticsEvent(
      eventName: 'user_properties_updated',
      parameters: {
        'user_id': userId,
        'user_role': userRole,
        'has_active_loans': hasActiveLoans,
        'subscription_tier': subscriptionTier,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // Business-specific analytics for loan management
  static Future<void> logLoanDisbursement(String loanId, double amount) async {
    await _sendAnalyticsEvent(
      eventName: 'loan_disbursed',
      parameters: {
        'loan_id': loanId,
        'amount': amount,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  static Future<void> logLoanRepayment(String loanId, double amount, String method) async {
    await _sendAnalyticsEvent(
      eventName: 'loan_repaid',
      parameters: {
        'loan_id': loanId,
        'amount': amount,
        'repayment_method': method,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  static Future<void> logProviderAction(String action, String loanId, {String? providerId}) async {
    await _sendAnalyticsEvent(
      eventName: 'provider_action',
      parameters: {
        'action': action,
        'loan_id': loanId,
        'provider_id': providerId,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // Private helper method to send events to your backend
  static Future<void> _sendAnalyticsEvent({
    required String eventName,
    required Map<String, dynamic> parameters,
  }) async {
    try {
      await ApiService.post('/analytics/events', data: {
        'event_name': eventName,
        'parameters': parameters,
        'platform': _getPlatform(),
      });
      
      // Log to console in debug mode
      if (kDebugMode) {
        debugPrint('📊 ANALYTICS: $eventName - $parameters');
      }
    } catch (e) {
      // Silently fail for analytics - don't break the app
      if (kDebugMode) {
        debugPrint('⚠️ Analytics failed for $eventName: $e');
      }
    }
  }

  // Utility methods
  static String _getPlatform() {
    return '${defaultTargetPlatform.name}';
  }

  static Future<String> _getAppVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return '${packageInfo.version} (${packageInfo.buildNumber})';
  }

  // Optional: Performance tracking
  static Future<T> trackPerformance<T>(
    String operationName,
    Future<T> Function() operation,
  ) async {
    final stopwatch = Stopwatch()..start();
    try {
      final result = await operation();
      stopwatch.stop();
      
      await _sendAnalyticsEvent(
        eventName: 'performance_metric',
        parameters: {
          'operation_name': operationName,
          'duration_ms': stopwatch.elapsedMilliseconds,
          'success': true,
        },
      );
      
      return result;
    } catch (e, stack) {
      stopwatch.stop();
      await recordError(e, stack, context: operationName);
      
      await _sendAnalyticsEvent(
        eventName: 'performance_metric',
        parameters: {
          'operation_name': operationName,
          'duration_ms': stopwatch.elapsedMilliseconds,
          'success': false,
          'error': e.toString(),
        },
      );
      
      rethrow;
    }
  }
}