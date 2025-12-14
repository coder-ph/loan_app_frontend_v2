import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/features/loans/data/models/loan_models.dart';
import 'package:loan_app/shared/services/api_service.dart';
import 'package:loan_app/features/dashboard/presentation/providers/dashboard_provider.dart';

class LoansState {
  final List<Loan> activeLoans;
  final Loan? selectedLoan;
  final LoanMetrics? loanMetrics;
  final PaymentBreakdown? paymentBreakdown;
  final bool isLoading;
  final String? error;
  final int totalActiveLoans; 
  final double totalOutstanding;
  final double totalMonthlyPayment;

  LoansState({
    this.activeLoans = const [],
    this.selectedLoan,
    this.loanMetrics,
    this.paymentBreakdown,
    this.isLoading = false,
    this.error,
    this.totalActiveLoans = 0, 
    this.totalOutstanding = 0,
    this.totalMonthlyPayment = 0,
  });

  LoansState copyWith({
    List<Loan>? activeLoans,
    Loan? selectedLoan,
    LoanMetrics? loanMetrics,
    PaymentBreakdown? paymentBreakdown,
    bool? isLoading,
    String? error,
    int? totalActiveLoans, 
    double? totalOutstanding,
    double? totalMonthlyPayment,
  }) {
    return LoansState(
      activeLoans: activeLoans ?? this.activeLoans,
      selectedLoan: selectedLoan ?? this.selectedLoan,
      loanMetrics: loanMetrics ?? this.loanMetrics,
      paymentBreakdown: paymentBreakdown ?? this.paymentBreakdown,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      totalActiveLoans: totalActiveLoans ?? this.totalActiveLoans, 
      totalOutstanding: totalOutstanding ?? this.totalOutstanding,
      totalMonthlyPayment: totalMonthlyPayment ?? this.totalMonthlyPayment,
    );
  }
}

class LoansNotifier extends Notifier<LoansState> {
  @override
  LoansState build() {
    return LoansState();
  }

  Future<void> refreshAllLoanData() async {
    await loadActiveLoans();
    
    // Also refresh the dashboard data
    final dashboardNotifier = ref.read(dashboardProvider.notifier);
    await dashboardNotifier.refreshData();
  }

  Future<void> loadActiveLoans() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      print('🔄 Loading active loans...');
      final response = await ApiService.get('/users/active-loans'); // Note: Changed endpoint
      
      print('📊 Active loans response: ${response.data}');
      
      if (response.data['success'] == true) {
        final activeLoansResponse = ActiveLoansResponse.fromJson(response.data['data']);
        
        print('✅ Active loans loaded: ${activeLoansResponse.activeLoans.length} loans');
        
        state = state.copyWith(
          activeLoans: activeLoansResponse.activeLoans,
          totalActiveLoans: activeLoansResponse.totalActiveLoans, 
          totalOutstanding: activeLoansResponse.totalOutstanding,
          totalMonthlyPayment: activeLoansResponse.totalMonthlyPayment,
          isLoading: false,
          error: null,
        );
      } else {
        final errorMessage = response.data['message'] ?? 'Failed to load active loans';
        print('❌ API returned error: $errorMessage');
        state = state.copyWith(
          error: errorMessage,
          isLoading: false,
        );
      }
    } catch (error) {
      print('❌ Error loading active loans: $error');
      state = state.copyWith(
        error: 'Error loading active loans: ${error.toString()}',
        isLoading: false,
      );
    }
  }

  Future<void> loadLoanDetails(String loanId) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      print('🔄 Loading loan details for: $loanId');
      final response = await ApiService.get('/loans/$loanId');
      
      print('📊 Loan details response: ${response.data}');
      
      if (response.data['success'] == true) {
        final loanData = response.data['data'];
        
        // Handle different response structures
        Loan loan;
        LoanMetrics metrics;
        PaymentBreakdown breakdown;
        
        if (loanData['loan'] != null) {
          loan = Loan.fromJson(loanData['loan']);
          metrics = LoanMetrics.fromJson(loanData['metrics'] ?? {});
          breakdown = PaymentBreakdown.fromJson(loanData['paymentBreakdown'] ?? {});
        } else {
          // If the structure is different, try to parse the main object as a loan
          loan = Loan.fromJson(loanData);
          metrics = LoanMetrics.fromJson({});
          breakdown = PaymentBreakdown.fromJson({});
        }
        
        state = state.copyWith(
          selectedLoan: loan,
          loanMetrics: metrics,
          paymentBreakdown: breakdown,
          isLoading: false,
          error: null,
        );
        
        print('✅ Loan details loaded successfully');
      } else {
        final errorMessage = response.data['message'] ?? 'Failed to load loan details';
        print('❌ API returned error: $errorMessage');
        state = state.copyWith(
          error: errorMessage,
          isLoading: false,
        );
      }
    } catch (error) {
      print('❌ Error loading loan details: $error');
      state = state.copyWith(
        error: 'Error loading loan details: ${error.toString()}',
        isLoading: false,
      );
    }
  }

  Future<void> refreshActiveLoans() async {
    await loadActiveLoans();
  }

  void clearSelectedLoan() {
    state = state.copyWith(
      selectedLoan: null,
      loanMetrics: null,
      paymentBreakdown: null,
    );
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

final loansProvider = NotifierProvider<LoansNotifier, LoansState>(() {
  return LoansNotifier();
});