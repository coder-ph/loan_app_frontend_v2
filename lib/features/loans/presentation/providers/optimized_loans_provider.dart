import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/features/loans/data/models/loan_models.dart';
import 'package:loan_app/shared/services/api_service.dart';
import 'package:loan_app/core/utils/performance_utils.dart';

class OptimizedLoansState {
  final List<Loan> activeLoans;
  final Loan? selectedLoan;
  final LoanMetrics? loanMetrics;
  final PaymentBreakdown? paymentBreakdown;
  final bool isLoading;
  final String? error;
  final int totalActiveLoans;
  final double totalOutstanding;
  final double totalMonthlyPayment;
  final Map<String, Loan> _loanCache;

  OptimizedLoansState({
    List<Loan>? activeLoans,
    this.selectedLoan,
    this.loanMetrics,
    this.paymentBreakdown,
    this.isLoading = false,
    this.error,
    this.totalActiveLoans = 0,
    this.totalOutstanding = 0,
    this.totalMonthlyPayment = 0,
    Map<String, Loan>? loanCache,
  })  : activeLoans = activeLoans ?? const [],
        _loanCache = loanCache ?? {};

  OptimizedLoansState copyWith({
    List<Loan>? activeLoans,
    Loan? selectedLoan,
    LoanMetrics? loanMetrics,
    PaymentBreakdown? paymentBreakdown,
    bool? isLoading,
    String? error,
    int? totalActiveLoans,
    double? totalOutstanding,
    double? totalMonthlyPayment,
    Map<String, Loan>? loanCache,
  }) {
    return OptimizedLoansState(
      activeLoans: activeLoans ?? this.activeLoans,
      selectedLoan: selectedLoan ?? this.selectedLoan,
      loanMetrics: loanMetrics ?? this.loanMetrics,
      paymentBreakdown: paymentBreakdown ?? this.paymentBreakdown,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      totalActiveLoans: totalActiveLoans ?? this.totalActiveLoans,
      totalOutstanding: totalOutstanding ?? this.totalOutstanding,
      totalMonthlyPayment: totalMonthlyPayment ?? this.totalMonthlyPayment,
      loanCache: loanCache ?? _loanCache,
    );
  }

  // Cache management
  Loan? getCachedLoan(String loanId) => _loanCache[loanId];
  void cacheLoan(Loan loan) => _loanCache[loan.id] = loan;
  void clearCache() => _loanCache.clear();
}

class OptimizedLoansNotifier extends Notifier<OptimizedLoansState> {
  @override
  OptimizedLoansState build() {
    return OptimizedLoansState();
  }

  Future<void> loadActiveLoans() async {
    // Check cache first for quick response
    if (state.activeLoans.isNotEmpty && !state.isLoading) {
      return;
    }

    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await PerformanceUtils.measurePerformance(
        'Load Active Loans API',
        () => ApiService.get('/loans/active-loans'),
      );
      
      if (response.data['success'] == true) {
        final activeLoansResponse = ActiveLoansResponse.fromJson(response.data['data']);
        
        // Cache individual loans
        final newCache = Map<String, Loan>.from(state._loanCache);
        for (final loan in activeLoansResponse.activeLoans) {
          newCache[loan.id] = loan;
        }
        
        state = state.copyWith(
          activeLoans: activeLoansResponse.activeLoans,
          totalActiveLoans: activeLoansResponse.totalActiveLoans,
          totalOutstanding: activeLoansResponse.totalOutstanding,
          totalMonthlyPayment: activeLoansResponse.totalMonthlyPayment,
          isLoading: false,
          loanCache: newCache,
        );
      } else {
        state = state.copyWith(
          error: 'Failed to load active loans',
          isLoading: false,
        );
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error loading active loans: $error',
        isLoading: false,
      );
    }
  }

  Future<void> loadLoanDetails(String loanId) async {
    // Check cache first
    final cachedLoan = state.getCachedLoan(loanId);
    if (cachedLoan != null && state.loanMetrics != null) {
      return;
    }

    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await PerformanceUtils.measurePerformance(
        'Load Loan Details API',
        () => ApiService.get('/loans/$loanId'),
      );
      
      if (response.data['success'] == true) {
        final loanData = response.data['data'];
        final loan = Loan.fromJson(loanData['loan']);
        final metrics = LoanMetrics.fromJson(loanData['metrics']);
        final breakdown = PaymentBreakdown.fromJson(loanData['paymentBreakdown']);
        
        // Update cache
        state.cacheLoan(loan);
        
        state = state.copyWith(
          selectedLoan: loan,
          loanMetrics: metrics,
          paymentBreakdown: breakdown,
          isLoading: false,
        );
      } else {
        state = state.copyWith(
          error: 'Failed to load loan details',
          isLoading: false,
        );
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error loading loan details: $error',
        isLoading: false,
      );
    }
  }

  Future<void> refreshActiveLoans() async {
    // Clear cache for fresh data
    state.clearCache();
    await loadActiveLoans();
  }

  void clearSelectedLoan() {
    state = state.copyWith(
      selectedLoan: null,
      loanMetrics: null,
      paymentBreakdown: null,
    );
  }

  // Batch operations for better performance
  Future<void> loadMultipleLoanDetails(List<String> loanIds) async {
    final futures = loanIds.map((id) => loadLoanDetails(id));
    await Future.wait(futures, eagerError: true);
  }
}

final optimizedLoansProvider = NotifierProvider<OptimizedLoansNotifier, OptimizedLoansState>(() {
  return OptimizedLoansNotifier();
});