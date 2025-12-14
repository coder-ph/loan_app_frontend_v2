import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/features/loans_advanced/data/models/disbursement_models.dart';
import 'package:loan_app/features/loans/data/models/loan_models.dart';
import 'package:loan_app/shared/services/api_service.dart';

class DisbursementState {
  final bool isLoading;
  final String? error;
  final DisbursementStats? stats;
  final List<DisbursementResponse> disbursements;
  final List<Loan> pendingDisbursementLoans;
  final List<BatchDisbursementResponse> batchDisbursements;
  final List<String> selectedLoans;
  final int currentDisbursementsPage;
  final bool hasMoreDisbursements;

  DisbursementState({
    this.isLoading = false,
    this.error,
    this.stats,
    this.disbursements = const [],
    this.pendingDisbursementLoans = const [],
    this.batchDisbursements = const [],
    this.selectedLoans = const [],
    this.currentDisbursementsPage = 1,
    this.hasMoreDisbursements = true,
  });

  DisbursementState copyWith({
    bool? isLoading,
    String? error,
    DisbursementStats? stats,
    List<DisbursementResponse>? disbursements,
    List<Loan>? pendingDisbursementLoans,
    List<BatchDisbursementResponse>? batchDisbursements,
    List<String>? selectedLoans,
    int? currentDisbursementsPage,
    bool? hasMoreDisbursements,
  }) {
    return DisbursementState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      stats: stats ?? this.stats,
      disbursements: disbursements ?? this.disbursements,
      pendingDisbursementLoans: pendingDisbursementLoans ?? this.pendingDisbursementLoans,
      batchDisbursements: batchDisbursements ?? this.batchDisbursements,
      selectedLoans: selectedLoans ?? this.selectedLoans,
      currentDisbursementsPage: currentDisbursementsPage ?? this.currentDisbursementsPage,
      hasMoreDisbursements: hasMoreDisbursements ?? this.hasMoreDisbursements,
    );
  }
}

class DisbursementNotifier extends Notifier<DisbursementState> {
  @override
  DisbursementState build() {
    return DisbursementState();
  }

  Future<void> loadDisbursementStats() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/admin/disbursements/stats');
      
      if (response.data['success'] == true) {
        final stats = DisbursementStats.fromJson(response.data['data']);
        state = state.copyWith(
          isLoading: false,
          stats: stats,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load disbursement statistics',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading disbursement stats: $error',
      );
    }
  }

  Future<void> loadPendingDisbursementLoans() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/admin/loans/pending-disbursement');
      
      if (response.data['success'] == true) {
        final loans = (response.data['data'] as List)
            .map((loan) => Loan.fromJson(loan))
            .toList();
        
        state = state.copyWith(
          isLoading: false,
          pendingDisbursementLoans: loans,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load pending disbursement loans',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading pending disbursement loans: $error',
      );
    }
  }

  Future<void> loadDisbursements({int page = 1, String? status}) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final Map<String, dynamic> params = {
        'page': page,
        'limit': 20,
      };
      
      if (status != null && status != 'ALL') {
        params['status'] = status;
      }
      
      final response = await ApiService.get('/admin/disbursements', queryParameters: params);
      
      if (response.data['success'] == true) {
        final disbursements = (response.data['data']['disbursements'] as List)
            .map((d) => DisbursementResponse.fromJson(d))
            .toList();
        
        state = state.copyWith(
          isLoading: false,
          disbursements: page == 1 ? disbursements : [...state.disbursements, ...disbursements],
          currentDisbursementsPage: page,
          hasMoreDisbursements: page < (response.data['data']['totalPages'] ?? 1),
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load disbursements',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading disbursements: $error',
      );
    }
  }

  Future<void> loadBatchDisbursements() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/admin/disbursements/batch');
      
      if (response.data['success'] == true) {
        final batchDisbursements = (response.data['data'] as List)
            .map((b) => BatchDisbursementResponse.fromJson(b))
            .toList();
        
        state = state.copyWith(
          isLoading: false,
          batchDisbursements: batchDisbursements,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load batch disbursements',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading batch disbursements: $error',
      );
    }
  }

  Future<bool> disburseSingleLoan(DisbursementRequest request) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.post(
        '/admin/disbursements/disburse',
        data: request.toJson(),
      );
      
      if (response.data['success'] == true) {
        // Reload pending loans and disbursements
        await Future.wait([
          loadPendingDisbursementLoans(),
          loadDisbursements(page: 1),
        ]);
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.data['message'] ?? 'Failed to disburse loan',
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error disbursing loan: $error',
      );
      return false;
    }
  }

  Future<bool> processBatchDisbursement(BatchDisbursementRequest request) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.post(
        '/admin/disbursements/batch-disburse',
        data: request.toJson(),
      );
      
      if (response.data['success'] == true) {
        // Reload data
        await Future.wait([
          loadPendingDisbursementLoans(),
          loadBatchDisbursements(),
          loadDisbursements(page: 1),
        ]);
        // Clear selection
        state = state.copyWith(selectedLoans: []);
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.data['message'] ?? 'Failed to process batch disbursement',
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error processing batch disbursement: $error',
      );
      return false;
    }
  }

  Future<bool> cancelDisbursement(String disbursementId) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.post(
        '/admin/disbursements/$disbursementId/cancel',
      );
      
      if (response.data['success'] == true) {
        // Reload disbursements
        await loadDisbursements(page: state.currentDisbursementsPage);
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.data['message'] ?? 'Failed to cancel disbursement',
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error cancelling disbursement: $error',
      );
      return false;
    }
  }

  Future<bool> retryFailedDisbursement(String disbursementId) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.post(
        '/admin/disbursements/$disbursementId/retry',
      );
      
      if (response.data['success'] == true) {
        // Reload disbursements
        await loadDisbursements(page: state.currentDisbursementsPage);
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.data['message'] ?? 'Failed to retry disbursement',
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error retrying disbursement: $error',
      );
      return false;
    }
  }

  void toggleLoanSelection(String loanId) {
    final selected = List<String>.from(state.selectedLoans);
    
    if (selected.contains(loanId)) {
      selected.remove(loanId);
    } else {
      selected.add(loanId);
    }
    
    state = state.copyWith(selectedLoans: selected);
  }

  void selectAllLoans() {
    final allIds = state.pendingDisbursementLoans.map((loan) => loan.id).toList();
    state = state.copyWith(selectedLoans: allIds);
  }

  void clearSelection() {
    state = state.copyWith(selectedLoans: []);
  }

  Future<void> refreshAllData() async {
    await Future.wait([
      loadDisbursementStats(),
      loadPendingDisbursementLoans(),
      loadDisbursements(page: 1),
      loadBatchDisbursements(),
    ]);
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

final disbursementProvider = NotifierProvider<DisbursementNotifier, DisbursementState>(() {
  return DisbursementNotifier();
});