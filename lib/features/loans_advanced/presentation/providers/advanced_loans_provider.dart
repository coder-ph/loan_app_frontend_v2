import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/features/loans_advanced/data/models/advanced_loan_models.dart';
import 'package:loan_app/shared/services/api_service.dart';

class AdvancedLoansState {
  final EarlyRepaymentCalculation? earlyRepaymentCalculation;
  final List<RestructuringRequest> restructuringRequests;
  final PaymentReminder? paymentReminder;
  final bool isLoading;
  final String? error;
  final bool bulkPaymentSuccess;
  final EarlyRepaymentEligibility? eligibility;

  AdvancedLoansState({
    this.earlyRepaymentCalculation,
    this.restructuringRequests = const [],
    this.paymentReminder,
    this.isLoading = false,
    this.error,
    this.bulkPaymentSuccess = false,
    this.eligibility,
  });

  AdvancedLoansState copyWith({
    EarlyRepaymentCalculation? earlyRepaymentCalculation,
    List<RestructuringRequest>? restructuringRequests,
    PaymentReminder? paymentReminder,
    bool? isLoading,
    String? error,
    bool? bulkPaymentSuccess,
    EarlyRepaymentEligibility? eligibility,
  }) {
    return AdvancedLoansState(
      earlyRepaymentCalculation: earlyRepaymentCalculation ?? this.earlyRepaymentCalculation,
      restructuringRequests: restructuringRequests ?? this.restructuringRequests,
      paymentReminder: paymentReminder ?? this.paymentReminder,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      bulkPaymentSuccess: bulkPaymentSuccess ?? this.bulkPaymentSuccess,
      eligibility: eligibility ?? this.eligibility,
    );
  }
}

class AdvancedLoansNotifier extends Notifier<AdvancedLoansState> {
  @override
  AdvancedLoansState build() {
    return AdvancedLoansState();
  }

  Future<EarlyRepaymentCalculation?> calculateEarlyRepayment({
    required String loanId,
    required double additionalAmount,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.post(
        '/loans/$loanId/early-repayment/calculate',
        data: {
          'additionalAmount': additionalAmount,
          'calculationDate': DateTime.now().toIso8601String(),
        },
      );
      
      if (response.data['success'] == true) {
        final calculation = EarlyRepaymentCalculation.fromJson(response.data['data']);
        
        state = state.copyWith(
          earlyRepaymentCalculation: calculation,
          isLoading: false,
        );
        
        return calculation;
      } else {
        state = state.copyWith(
          error: response.data['message'] ?? 'Failed to calculate early repayment savings',
          isLoading: false,
        );
        return null;
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error calculating early repayment: ${error.toString()}',
        isLoading: false,
      );
      return null;
    }
  }

  Future<bool> submitEarlyRepayment({
    required String loanId,
    required double amount,
    required String paymentMethod,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.post(
        '/loans/$loanId/early-repayment',
        data: {
          'amount': amount,
          'paymentMethod': paymentMethod,
          'transactionDate': DateTime.now().toIso8601String(),
        },
      );
      
      if (response.data['success'] == true) {
        state = state.copyWith(
          isLoading: false,
          bulkPaymentSuccess: true,
        );
        return true;
      } else {
        state = state.copyWith(
          error: response.data['message'] ?? 'Failed to process early repayment',
          isLoading: false,
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error processing early repayment: ${error.toString()}',
        isLoading: false,
      );
      return false;
    }
  }

  Future<bool> submitRestructuringRequest(RestructuringRequest request) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.post(
        '/loans/restructuring-requests',
        data: request.toJson(),
      );
      
      if (response.data['success'] == true) {
        final newRequest = RestructuringRequest.fromJson(response.data['data']);
        final updatedRequests = [...state.restructuringRequests, newRequest];
        
        state = state.copyWith(
          restructuringRequests: updatedRequests,
          isLoading: false,
        );
        return true;
      } else {
        state = state.copyWith(
          error: response.data['message'] ?? 'Failed to submit restructuring request',
          isLoading: false,
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error submitting restructuring request: ${error.toString()}',
        isLoading: false,
      );
      return false;
    }
  }

  Future<void> loadRestructuringRequests() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/loans/restructuring-requests');
      
      if (response.data['success'] == true) {
        final requests = (response.data['data'] as List)
            .map((req) => RestructuringRequest.fromJson(req))
            .toList();
        
        state = state.copyWith(
          restructuringRequests: requests,
          isLoading: false,
        );
      } else {
        state = state.copyWith(
          error: response.data['message'] ?? 'Failed to load restructuring requests',
          isLoading: false,
        );
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error loading restructuring requests: ${error.toString()}',
        isLoading: false,
      );
    }
  }

  Future<RestructuringRequest?> getRestructuringRequest(String requestId) async {
    try {
      final response = await ApiService.get('/loans/restructuring-requests/$requestId');
      
      if (response.data['success'] == true) {
        return RestructuringRequest.fromJson(response.data['data']);
      }
      return null;
    } catch (error) {
      print('Error loading restructuring request: $error');
      return null;
    }
  }

  Future<bool> cancelRestructuringRequest(String requestId) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.delete('/loans/restructuring-requests/$requestId');
      
      if (response.data['success'] == true) {
        final updatedRequests = state.restructuringRequests
            .where((request) => request.id != requestId)
            .toList();
        
        state = state.copyWith(
          restructuringRequests: updatedRequests,
          isLoading: false,
        );
        return true;
      } else {
        state = state.copyWith(
          error: response.data['message'] ?? 'Failed to cancel restructuring request',
          isLoading: false,
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error canceling restructuring request: ${error.toString()}',
        isLoading: false,
      );
      return false;
    }
  }

  Future<void> loadPaymentReminder(String loanId) async {
    try {
      final response = await ApiService.get('/loans/$loanId/reminder');
      
      if (response.data['success'] == true) {
        final reminder = PaymentReminder.fromJson(response.data['data']);
        state = state.copyWith(paymentReminder: reminder);
      }
    } catch (error) {
      print('Error loading payment reminder: $error');
    }
  }

  Future<bool> updatePaymentReminder(PaymentReminder reminder) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.put(
        '/loans/${reminder.loanId}/reminder',
        data: reminder.toJson(),
      );
      
      if (response.data['success'] == true) {
        final updatedReminder = PaymentReminder.fromJson(response.data['data']);
        state = state.copyWith(
          paymentReminder: updatedReminder,
          isLoading: false,
        );
        return true;
      } else {
        state = state.copyWith(
          error: response.data['message'] ?? 'Failed to update reminder',
          isLoading: false,
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error updating payment reminder: ${error.toString()}',
        isLoading: false,
      );
      return false;
    }
  }

  Future<bool> initiateBulkPayment(BulkPaymentRequest request) async {
    state = state.copyWith(isLoading: true, error: null, bulkPaymentSuccess: false);
    
    try {
      final response = await ApiService.post(
        '/repayments/bulk-pay',
        data: request.toJson(),
      );
      
      if (response.data['success'] == true) {
        state = state.copyWith(
          isLoading: false,
          bulkPaymentSuccess: true,
        );
        return true;
      } else {
        state = state.copyWith(
          error: response.data['message'] ?? 'Failed to initiate bulk payment',
          isLoading: false,
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error initiating bulk payment: ${error.toString()}',
        isLoading: false,
      );
      return false;
    }
  }

  Future<List<EarlyRepaymentCalculation>> getEarlyRepaymentHistory(String loanId) async {
    try {
      final response = await ApiService.get('/loans/$loanId/early-repayment/history');
      
      if (response.data['success'] == true) {
        final List<dynamic> data = response.data['data'];
        return data
            .map((calc) => EarlyRepaymentCalculation.fromJson(calc))
            .toList();
      }
      return [];
    } catch (error) {
      print('Error loading early repayment history: $error');
      return [];
    }
  }

  Future<EarlyRepaymentEligibility?> getEarlyRepaymentEligibility(String loanId) async {
    try {
      final response = await ApiService.get('/loans/$loanId/early-repayment/eligibility');
      
      if (response.data['success'] == true) {
        final eligibility = EarlyRepaymentEligibility.fromJson(response.data['data']);
        state = state.copyWith(eligibility: eligibility);
        return eligibility;
      }
      return null;
    } catch (error) {
      print('Error checking early repayment eligibility: $error');
      return null;
    }
  }

  void clearCalculation() {
    state = state.copyWith(earlyRepaymentCalculation: null);
  }

  void clearEligibility() {
    state = state.copyWith(eligibility: null);
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  void resetState() {
    state = AdvancedLoansState();
  }
}

final advancedLoansProvider = NotifierProvider<AdvancedLoansNotifier, AdvancedLoansState>(() {
  return AdvancedLoansNotifier();
});