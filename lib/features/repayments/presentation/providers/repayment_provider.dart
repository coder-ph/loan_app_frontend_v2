
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/features/repayments/data/models/repayment_models.dart';
import 'package:loan_app/features/repayments/data/models/payment_status_models.dart';
import 'package:loan_app/shared/services/api_service.dart';
import 'package:loan_app/core/utils/security_utils.dart';
import 'package:loan_app/core/utils/audit_logger.dart';

class RepaymentState {
  final bool isLoading;
  final String? error;
  final bool success;
  final RepaymentResponse? repaymentResponse;
  final List<Transaction> transactions;
  final List<Transaction> loanTransactions; 
  final PaginationInfo? pagination;
  final PaymentStatus? paymentStatus;
  final bool isPolling;
  final int remainingAttempts;

  RepaymentState({
    this.isLoading = false,
    this.error,
    this.success = false,
    this.repaymentResponse,
    this.transactions = const [],
    this.loanTransactions = const [], 
    this.pagination,
    this.paymentStatus,
    this.isPolling = false,
    this.remainingAttempts = 5,
  });

  RepaymentState copyWith({
    bool? isLoading,
    String? error,
    bool? success,
    RepaymentResponse? repaymentResponse,
    List<Transaction>? transactions,
    List<Transaction>? loanTransactions, 
    PaginationInfo? pagination,
    PaymentStatus? paymentStatus,
    bool? isPolling,
    int? remainingAttempts,
  }) {
    return RepaymentState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      success: success ?? this.success,
      repaymentResponse: repaymentResponse ?? this.repaymentResponse,
      transactions: transactions ?? this.transactions,
      loanTransactions: loanTransactions ?? this.loanTransactions, 
      pagination: pagination ?? this.pagination,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      isPolling: isPolling ?? this.isPolling,
      remainingAttempts: remainingAttempts ?? this.remainingAttempts,
    );
  }
}

class RateLimiter {
  final int maxAttempts;
  final Duration timeWindow;
  final List<DateTime> attempts = [];
  
  RateLimiter({this.maxAttempts = 5, this.timeWindow = const Duration(minutes: 10)});
  
  bool canAttempt() {
    final now = DateTime.now();
    attempts.removeWhere((attempt) => now.difference(attempt) > timeWindow);
    
    if (attempts.length >= maxAttempts) {
      return false;
    }
    
    attempts.add(now);
    return true;
  }
  
  int get remainingAttempts => maxAttempts - attempts.length;
  
  void reset() {
    attempts.clear();
  }
  
  Duration get timeUntilNextAttempt {
    if (attempts.isEmpty) return Duration.zero;
    
    final now = DateTime.now();
    final oldestAttempt = attempts.reduce((a, b) => a.isBefore(b) ? a : b);
    final nextAvailable = oldestAttempt.add(timeWindow);
    
    return nextAvailable.isAfter(now) ? nextAvailable.difference(now) : Duration.zero;
  }
}

class RetryConfig {
  final int maxRetries;
  final Duration initialDelay;
  final Duration maxDelay;
  
  const RetryConfig({
    this.maxRetries = 3,
    this.initialDelay = const Duration(seconds: 2),
    this.maxDelay = const Duration(seconds: 10),
  });
}

class RepaymentNotifier extends Notifier<RepaymentState> {
  Timer? _pollingTimer;
  final RateLimiter _rateLimiter = RateLimiter();
  int _pollCount = 0;
  static const int _maxPollCount = 60; // 5 minutes at 5-second intervals
  Duration _currentPollInterval = const Duration(seconds: 5);

  @override
  RepaymentState build() {
    return RepaymentState(
      remainingAttempts: _rateLimiter.remainingAttempts,
    );
  }

  // Public method to initiate polling
  void initiatePolling(String transactionId) {
    _startPolling(transactionId);
  }

// Add this method to the RepaymentNotifier class
Future<bool> initiateBulkRepayment({
  required double amount,
  required String phoneNumber,
}) async {
  // Rate limiting check
  if (!_rateLimiter.canAttempt()) {
    final timeUntilNext = _rateLimiter.timeUntilNextAttempt;
    final minutes = timeUntilNext.inMinutes;
    final seconds = timeUntilNext.inSeconds % 60;
    
    String timeMessage = '';
    if (minutes > 0) {
      timeMessage = '$minutes minute${minutes > 1 ? 's' : ''}';
      if (seconds > 0) {
        timeMessage += ' and $seconds second${seconds > 1 ? 's' : ''}';
      }
    } else {
      timeMessage = '$seconds second${seconds > 1 ? 's' : ''}';
    }
    
    state = state.copyWith(
      error: 'Too many payment attempts. Please try again in $timeMessage.',
      isLoading: false,
      remainingAttempts: _rateLimiter.remainingAttempts,
    );
    return false;
  }

  // Security validation
  if (!SecurityUtils.isValidAmount(amount)) {
    state = state.copyWith(
      error: 'Invalid payment amount. Amount must be between KSh 1 and KSh 1,000,000.',
      isLoading: false,
      remainingAttempts: _rateLimiter.remainingAttempts,
    );
    return false;
  }

  if (!SecurityUtils.isValidPhoneNumber(phoneNumber)) {
    state = state.copyWith(
      error: 'Invalid phone number format. Please use a valid Kenyan number (e.g., 254712345678).',
      isLoading: false,
      remainingAttempts: _rateLimiter.remainingAttempts,
    );
    return false;
  }

  state = state.copyWith(
    isLoading: true, 
    error: null, 
    success: false,
    remainingAttempts: _rateLimiter.remainingAttempts,
  );
  
  try {
    final request = RepaymentRequest(
      amount: amount,
      phoneNumber: phoneNumber,
    );
    
    // Log bulk payment initiation
    AuditLogger.logPaymentEvent(
      eventType: 'BULK_PAYMENT_INITIATED',
      transactionId: 'bulk_pending_${DateTime.now().millisecondsSinceEpoch}',
      amount: amount,
      phoneNumber: SecurityUtils.maskPhoneNumber(phoneNumber),
      loanId: 'BULK_PAYMENT',
      userId: 'current_user',
      additionalInfo: 'Bulk payment for all active loans',
    );

    final response = await ApiService.post(
      '/repayments/bulk-repay',
      data: request.toJson(),
    ).timeout(const Duration(seconds: 30));
    
    if (response.data['success'] == true) {
      final repaymentResponse = RepaymentResponse.fromJson(response.data['data']);
      
      state = state.copyWith(
        isLoading: false,
        success: true,
        repaymentResponse: repaymentResponse,
        remainingAttempts: _rateLimiter.remainingAttempts,
      );

      // Log successful bulk payment initiation
      AuditLogger.logPaymentEvent(
        eventType: 'BULK_PAYMENT_INITIATION_SUCCESS',
        transactionId: repaymentResponse.transactionId,
        amount: amount,
        phoneNumber: SecurityUtils.maskPhoneNumber(phoneNumber),
        loanId: 'BULK_PAYMENT',
        userId: 'current_user',
        additionalInfo: 'Bulk payment checkout ID: ${repaymentResponse.checkoutRequestId}',
      );

      // Start polling for payment status
      _startPolling(repaymentResponse.transactionId);
      
      return true;
    } else {
      final errorMessage = response.data['message'] ?? 'Failed to initiate bulk repayment';
      _handleApiError(errorMessage, response.statusCode);
      return false;
    }
  } on TimeoutException {
    state = state.copyWith(
      isLoading: false,
      error: 'Bulk payment request timed out. Please check your internet connection and try again.',
      remainingAttempts: _rateLimiter.remainingAttempts,
    );
    
    AuditLogger.logSecurityEvent(
      eventType: 'BULK_PAYMENT_TIMEOUT',
      description: 'Bulk payment initiation timeout',
      userId: 'current_user',
    );
    
    return false;
  } catch (error) {
    _handleNetworkError(error);
    return false;
  }
}

Future<void> loadLoanTransactions(String loanId, {int page = 1}) async {
  state = state.copyWith(isLoading: true, error: null);
  
  try {
    final Map<String, dynamic> params = {
      'page': page,
      'limit': 20, 
    };
    
    final response = await ApiService.get(
      '/repayments/loans/$loanId/transactions', 
      queryParameters: params, 
    ).timeout(const Duration(seconds: 15));
    
    if (response.data['success'] == true) {
      final transactionResponse = TransactionListResponse.fromJson(response.data['data']);
      
      state = state.copyWith(
        loanTransactions: transactionResponse.transactions, // Add this field to RepaymentState
        pagination: transactionResponse.pagination,
        isLoading: false,
      );
      
      AuditLogger.logPaymentEvent(
        eventType: 'LOAN_TRANSACTIONS_LOADED',
        transactionId: 'batch_${DateTime.now().millisecondsSinceEpoch}',
        amount: 0,
        phoneNumber: 'N/A',
        loanId: loanId,
        userId: 'current_user',
        additionalInfo: 'Loaded ${transactionResponse.transactions.length} transactions for loan $loanId',
      );
    } else {
      state = state.copyWith(
        error: 'Failed to load repayment history: ${response.data['message']}',
        isLoading: false,
      );
    }
  } on TimeoutException {
    state = state.copyWith(
      error: 'Loading repayment history timed out. Please try again.',
      isLoading: false,
    );
  } catch (error) {
    _handleNetworkError(error);
  }
}


Future<void> refreshLoanTransactions(String loanId) async {
  await loadLoanTransactions(loanId);
}

  // Main repayment initiation method
  Future<bool> initiateRepayment({
    required String loanId,
    required double amount,
    required String phoneNumber,
  }) async {
    // Rate limiting check
    if (!_rateLimiter.canAttempt()) {
      final timeUntilNext = _rateLimiter.timeUntilNextAttempt;
      final minutes = timeUntilNext.inMinutes;
      final seconds = timeUntilNext.inSeconds % 60;
      
      String timeMessage = '';
      if (minutes > 0) {
        timeMessage = '$minutes minute${minutes > 1 ? 's' : ''}';
        if (seconds > 0) {
          timeMessage += ' and $seconds second${seconds > 1 ? 's' : ''}';
        }
      } else {
        timeMessage = '$seconds second${seconds > 1 ? 's' : ''}';
      }
      
      state = state.copyWith(
        error: 'Too many payment attempts. Please try again in $timeMessage.',
        isLoading: false,
        remainingAttempts: _rateLimiter.remainingAttempts,
      );
      return false;
    }

    // Security validation
    if (!SecurityUtils.isValidAmount(amount)) {
      state = state.copyWith(
        error: 'Invalid payment amount. Amount must be between KSh 1 and KSh 1,000,000.',
        isLoading: false,
        remainingAttempts: _rateLimiter.remainingAttempts,
      );
      return false;
    }

    if (!SecurityUtils.isValidPhoneNumber(phoneNumber)) {
      state = state.copyWith(
        error: 'Invalid phone number format. Please use a valid Kenyan number (e.g., 254712345678).',
        isLoading: false,
        remainingAttempts: _rateLimiter.remainingAttempts,
      );
      return false;
    }

    state = state.copyWith(
      isLoading: true, 
      error: null, 
      success: false,
      remainingAttempts: _rateLimiter.remainingAttempts,
    );
    
    try {
      final request = RepaymentRequest(
        amount: amount,
        phoneNumber: phoneNumber,
      );
      
      // Log payment initiation
      AuditLogger.logPaymentEvent(
        eventType: 'PAYMENT_INITIATED',
        transactionId: 'pending_${DateTime.now().millisecondsSinceEpoch}',
        amount: amount,
        phoneNumber: SecurityUtils.maskPhoneNumber(phoneNumber),
        loanId: loanId,
        userId: 'current_user', // This should come from auth in real implementation
        additionalInfo: 'Payment initiated via mobile app',
      );

      final response = await ApiService.post(
        '/repayments/loans/$loanId/repay',
        data: request.toJson(),
      ).timeout(const Duration(seconds: 30));
      
      if (response.data['success'] == true) {
        final repaymentResponse = RepaymentResponse.fromJson(response.data['data']);
        
        state = state.copyWith(
          isLoading: false,
          success: true,
          repaymentResponse: repaymentResponse,
          remainingAttempts: _rateLimiter.remainingAttempts,
        );

        // Log successful initiation
        AuditLogger.logPaymentEvent(
          eventType: 'PAYMENT_INITIATION_SUCCESS',
          transactionId: repaymentResponse.transactionId,
          amount: amount,
          phoneNumber: SecurityUtils.maskPhoneNumber(phoneNumber),
          loanId: loanId,
          userId: 'current_user',
          additionalInfo: 'Checkout ID: ${repaymentResponse.checkoutRequestId}',
        );

        // Start polling for payment status
        _startPolling(repaymentResponse.transactionId);
        
        return true;
      } else {
        final errorMessage = response.data['message'] ?? 'Failed to initiate repayment';
        _handleApiError(errorMessage, response.statusCode);
        return false;
      }
    } on TimeoutException {
      state = state.copyWith(
        isLoading: false,
        error: 'Payment request timed out. Please check your internet connection and try again.',
        remainingAttempts: _rateLimiter.remainingAttempts,
      );
      
      AuditLogger.logSecurityEvent(
        eventType: 'PAYMENT_TIMEOUT',
        description: 'Payment initiation timeout for loan $loanId',
        userId: 'current_user',
      );
      
      return false;
    } catch (error) {
      _handleNetworkError(error);
      return false;
    }
  }

  // Retry mechanism for failed payments
  Future<bool> retryPayment({
    required String loanId,
    required double amount,
    required String phoneNumber,
    RetryConfig retryConfig = const RetryConfig(),
  }) async {
    int attempt = 0;
    Duration delay = retryConfig.initialDelay;
    
    while (attempt < retryConfig.maxRetries) {
      attempt++;
      
      AuditLogger.logPaymentEvent(
        eventType: 'PAYMENT_RETRY_ATTEMPT',
        transactionId: 'retry_${DateTime.now().millisecondsSinceEpoch}',
        amount: amount,
        phoneNumber: SecurityUtils.maskPhoneNumber(phoneNumber),
        loanId: loanId,
        userId: 'current_user',
        additionalInfo: 'Retry attempt $attempt of ${retryConfig.maxRetries}',
      );

      final success = await initiateRepayment(
        loanId: loanId,
        amount: amount,
        phoneNumber: phoneNumber,
      );
      
      if (success) {
        return true;
      }
      
      if (attempt < retryConfig.maxRetries) {
        await Future.delayed(delay);
        // Exponential backoff
        delay = Duration(milliseconds: (delay.inMilliseconds * 1.5).toInt().clamp(
          retryConfig.initialDelay.inMilliseconds,
          retryConfig.maxDelay.inMilliseconds,
        ));
      }
    }
    
    AuditLogger.logPaymentEvent(
      eventType: 'PAYMENT_RETRY_EXHAUSTED',
      transactionId: 'retry_exhausted_${DateTime.now().millisecondsSinceEpoch}',
      amount: amount,
      phoneNumber: SecurityUtils.maskPhoneNumber(phoneNumber),
      loanId: loanId,
      userId: 'current_user',
      additionalInfo: 'All $retryConfig.maxRetries retry attempts failed',
    );
    
    return false;
  }

  // Polling mechanism for payment status
  void _startPolling(String transactionId) {
    _stopPolling();
    _pollCount = 0;
    _currentPollInterval = const Duration(seconds: 5);
    
    state = state.copyWith(isPolling: true);
    
    // Immediate first check
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPaymentStatus(transactionId);
    });
    
    // Start polling with initial interval
    _startPollingTimer(transactionId, _currentPollInterval);
  }

  void _startPollingTimer(String transactionId, Duration interval) {
  _pollingTimer = Timer.periodic(interval, (timer) async {
    _pollCount++;
    
    // Gradually increase interval after first few checks
    if (_pollCount > 6 && _currentPollInterval.inSeconds < 30) {
      _currentPollInterval = const Duration(seconds: 10);
      timer.cancel();
      _startPollingTimer(transactionId, _currentPollInterval);
      return;
    }
    
    await _checkPaymentStatus(transactionId);
    
    // Stop conditions
    final status = state.paymentStatus;
    if (status != null && (status.isCompleted || status.isFailed || status.isCancelled)) {
      _stopPolling();
      
      // Log polling completion - ADD THIS MISSING CALL
      AuditLogger.logPaymentEvent(
        eventType: 'POLLING_COMPLETED',
        transactionId: transactionId,
        amount: 0, // Amount not needed for this event
        phoneNumber: 'N/A',
        loanId: 'N/A',
        userId: 'current_user',
        additionalInfo: 'Final status: ${status.status} after $_pollCount polls',
      );
    } else if (_pollCount >= _maxPollCount) {
      _stopPolling();
      state = state.copyWith(
        error: 'Payment status check timeout. Please check your M-Pesa messages or transaction history.',
      );
      
      AuditLogger.logSecurityEvent(
        eventType: 'POLLING_TIMEOUT',
        description: 'Payment status polling timeout for transaction $transactionId',
        userId: 'current_user',
      );
    }
  });
}


  void _stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _pollCount = 0;
    _currentPollInterval = const Duration(seconds: 5);
    state = state.copyWith(isPolling: false);
  }

  // Manual method to stop polling
  void stopPolling() {
    _stopPolling();
  }

  Future<void> _checkPaymentStatus(String transactionId) async {
    try {
      if (!SecurityUtils.isValidTransactionId(transactionId)) {
        AuditLogger.logSecurityEvent(
          eventType: 'INVALID_TRANSACTION_ID',
          description: 'Invalid transaction ID format: $transactionId',
          userId: 'current_user',
        );
        return;
      }
      
      final response = await ApiService.get('/repayments/status/$transactionId')
          .timeout(const Duration(seconds: 10));
      
      if (response.data['success'] == true) {
        final paymentStatus = PaymentStatus.fromJson(response.data['data']);
        final previousStatus = state.paymentStatus?.status;
        
        state = state.copyWith(paymentStatus: paymentStatus);
        
        // Log status changes
        if (previousStatus != paymentStatus.status) {
          AuditLogger.logPaymentEvent(
            eventType: 'PAYMENT_STATUS_CHANGED',
            transactionId: transactionId,
            amount: 0,
            phoneNumber: 'N/A',
            loanId: 'N/A',
            userId: 'current_user',
            additionalInfo: 'Status changed from $previousStatus to ${paymentStatus.status}',
          );
        }
        
        
        if (paymentStatus.isCompleted) {
          AuditLogger.logPaymentEvent(
            eventType: 'PAYMENT_COMPLETED',
            transactionId: transactionId,
            amount: state.repaymentResponse?.amountPaid ?? 0,
            phoneNumber: 'masked',
            loanId: 'N/A',
            userId: 'current_user',
            additionalInfo: 'M-Pesa Code: ${paymentStatus.mpesaCode}',
          );
        } else if (paymentStatus.isFailed) {
          AuditLogger.logPaymentEvent(
            eventType: 'PAYMENT_FAILED',
            transactionId: transactionId,
            amount: state.repaymentResponse?.amountPaid ?? 0,
            phoneNumber: 'masked',
            loanId: 'N/A',
            userId: 'current_user',
            additionalInfo: 'Failure reason: ${paymentStatus.description}',
          );
        }
      } else {
        AuditLogger.logSecurityEvent(
          eventType: 'STATUS_CHECK_API_ERROR',
          description: 'Status check API error for transaction $transactionId: ${response.data['message']}',
          userId: 'current_user',
        );
      }
    } on TimeoutException {
      AuditLogger.logSecurityEvent(
        eventType: 'STATUS_CHECK_TIMEOUT',
        description: 'Status check timeout for transaction $transactionId',
        userId: 'current_user',
      );
    } catch (error) {
      AuditLogger.logSecurityEvent(
        eventType: 'STATUS_CHECK_ERROR',
        description: 'Status check error for transaction $transactionId: $error',
        userId: 'current_user',
      );
      // Don't stop polling on network errors - continue trying
    }
  }

  // Transaction history management
  Future<void> loadTransactions({String? status, int page = 1}) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final Map<String, dynamic> params = {
        'page': page,
        'limit': 10,
      };
      
      if (status != null && status != 'ALL') {
        params['status'] = status;
      }
      
      final response = await ApiService.get('/repayments/transactions', queryParameters: params)
          .timeout(const Duration(seconds: 15));
      
      if (response.data['success'] == true) {
        final transactionResponse = TransactionListResponse.fromJson(response.data['data']);
        
        state = state.copyWith(
          transactions: transactionResponse.transactions,
          pagination: transactionResponse.pagination,
          isLoading: false,
        );
        
        AuditLogger.logPaymentEvent(
          eventType: 'TRANSACTIONS_LOADED',
          transactionId: 'batch_${DateTime.now().millisecondsSinceEpoch}',
          amount: 0,
          phoneNumber: 'N/A',
          loanId: 'N/A',
          userId: 'current_user',
          additionalInfo: 'Loaded ${transactionResponse.transactions.length} transactions, page $page',
        );
      } else {
        state = state.copyWith(
          error: 'Failed to load transactions: ${response.data['message']}',
          isLoading: false,
        );
      }
    } on TimeoutException {
      state = state.copyWith(
        error: 'Loading transactions timed out. Please try again.',
        isLoading: false,
      );
    } catch (error) {
      _handleNetworkError(error);
    }
  }

  Future<void> refreshTransactions() async {
    await loadTransactions();
  }

  // Error handling methods
  void _handleApiError(String message, int? statusCode) {
    String userFriendlyMessage;
    
    switch (statusCode) {
      case 400:
        userFriendlyMessage = 'Invalid payment request. Please check the amount and phone number.';
        break;
      case 401:
        userFriendlyMessage = 'Session expired. Please log in again to continue.';
        break;
      case 403:
        userFriendlyMessage = 'Payment not allowed for this loan. Please contact support.';
        break;
      case 404:
        userFriendlyMessage = 'Loan not found. Please check the loan details.';
        break;
      case 409:
        userFriendlyMessage = 'A payment is already in progress for this loan.';
        break;
      case 429:
        userFriendlyMessage = 'Too many payment attempts. Please wait a few minutes before trying again.';
        break;
      case 500:
        userFriendlyMessage = 'Temporary service issue. Please try again in a moment.';
        break;
      case 503:
        userFriendlyMessage = 'Payment service is temporarily unavailable. Please try again later.';
        break;
      default:
        userFriendlyMessage = message;
    }
    
    state = state.copyWith(
      isLoading: false,
      error: userFriendlyMessage,
      remainingAttempts: _rateLimiter.remainingAttempts,
    );
    
    AuditLogger.logSecurityEvent(
      eventType: 'API_ERROR',
      description: 'API error $statusCode: $message',
      userId: 'current_user',
    );
  }

  void _handleNetworkError(dynamic error) {
    String errorMessage;
    
    if (error.toString().contains('SocketException') ||
        error.toString().contains('Network is unreachable')) {
      errorMessage = 'No internet connection. Please check your network settings and try again.';
    } else if (error.toString().contains('HandshakeException')) {
      errorMessage = 'Secure connection failed. Please check your date and time settings.';
    } else if (error.toString().contains('FormatException')) {
      errorMessage = 'Invalid response from server. Please try again.';
    } else {
      errorMessage = 'An unexpected error occurred: ${error.toString()}';
    }
    
    state = state.copyWith(
      isLoading: false,
      error: errorMessage,
      remainingAttempts: _rateLimiter.remainingAttempts,
    );
    
    AuditLogger.logSecurityEvent(
      eventType: 'NETWORK_ERROR',
      description: 'Network error: $error',
      userId: 'current_user',
    );
  }

  // Utility methods
  void clearError() {
    state = state.copyWith(error: null);
  }

  void resetRateLimiter() {
    _rateLimiter.reset();
    state = state.copyWith(remainingAttempts: _rateLimiter.remainingAttempts);
  }

  void resetState() {
    _stopPolling();
    _rateLimiter.reset();
    state = RepaymentState(remainingAttempts: _rateLimiter.remainingAttempts);
  }

  // Getter for current polling status
  bool get isPolling => state.isPolling;
  
  // Getter for remaining attempts
  int get remainingAttempts => _rateLimiter.remainingAttempts;
  
  // Getter for time until next attempt
  Duration get timeUntilNextAttempt => _rateLimiter.timeUntilNextAttempt;
}

final repaymentProvider = NotifierProvider<RepaymentNotifier, RepaymentState>(() {
  return RepaymentNotifier();
});