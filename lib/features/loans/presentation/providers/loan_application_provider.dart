import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';
import 'package:loan_app/shared/services/api_service.dart';

class LoanApplicationState {
  final bool isLoading;
  final String? error;
  final bool success;
  final LoanApplicationResponse? submittedApplication;
  final bool hasExistingApplication;

  LoanApplicationState({
    this.isLoading = false,
    this.error,
    this.success = false,
    this.submittedApplication,
    this.hasExistingApplication = false,
  });

  LoanApplicationState copyWith({
    bool? isLoading,
    String? error,
    bool? success,
    LoanApplicationResponse? submittedApplication,
    bool? hasExistingApplication,
  }) {
    return LoanApplicationState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      success: success ?? this.success,
      submittedApplication: submittedApplication ?? this.submittedApplication,
      hasExistingApplication: hasExistingApplication ?? this.hasExistingApplication,
    );
  }
}

class LoanApplicationNotifier extends Notifier<LoanApplicationState> {
  @override
  LoanApplicationState build() {
    return LoanApplicationState();
  }

  Future<bool> submitApplication({
    required double amount,
    required String purpose,
    required int term,
  }) async {
    state = state.copyWith(
      isLoading: true, 
      error: null, 
      success: false,
      hasExistingApplication: false,
    );
    
    try {
      final request = LoanApplicationRequest(
        amount: amount,
        purpose: purpose,
        term: term,
      );
      
      final response = await ApiService.post('/loan-applications', data: request.toJson());
      
      if (response.data['success'] == true) {
        final application = LoanApplicationResponse.fromJson(response.data['data']);
        state = state.copyWith(
          isLoading: false,
          success: true,
          submittedApplication: application,
        );
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.data['message'] ?? 'Failed to submit application',
        );
        return false;
      }
    } on DioException catch (error) {
      // Handle 409 Conflict (existing application)
      if (error.response?.statusCode == 409) {
        state = state.copyWith(
          isLoading: false,
          hasExistingApplication: true,
          error: error.response?.data?['message'] ?? 'You already have a pending application',
        );
        return false;
      }
      
      // Handle other errors
      state = state.copyWith(
        isLoading: false,
        error: 'Error submitting application: ${error.message}',
      );
      return false;
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error submitting application: $error',
      );
      return false;
    }
  }

  void resetState() {
    state = LoanApplicationState();
  }

  void clearExistingApplicationFlag() {
    state = state.copyWith(hasExistingApplication: false);
  }
}

final loanApplicationProvider = NotifierProvider<LoanApplicationNotifier, LoanApplicationState>(() {
  return LoanApplicationNotifier();
});