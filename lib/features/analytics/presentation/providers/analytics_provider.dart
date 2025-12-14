import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/features/analytics/data/models/analytics_models.dart';
import 'package:loan_app/shared/services/api_service.dart';

class AnalyticsState {
  final FinancialSummary? financialSummary;
  final List<MonthlyData> monthlyData;
  final List<PaymentSchedule> paymentSchedule;
  final List<FinancialInsight> insights;
  final bool isLoading;
  final String? error;

  AnalyticsState({
    this.financialSummary,
    this.monthlyData = const [],
    this.paymentSchedule = const [],
    this.insights = const [],
    this.isLoading = false,
    this.error,
  });

  AnalyticsState copyWith({
    FinancialSummary? financialSummary,
    List<MonthlyData>? monthlyData,
    List<PaymentSchedule>? paymentSchedule,
    List<FinancialInsight>? insights,
    bool? isLoading,
    String? error,
  }) {
    return AnalyticsState(
      financialSummary: financialSummary ?? this.financialSummary,
      monthlyData: monthlyData ?? this.monthlyData,
      paymentSchedule: paymentSchedule ?? this.paymentSchedule,
      insights: insights ?? this.insights,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class AnalyticsNotifier extends Notifier<AnalyticsState> {
  @override
  AnalyticsState build() {
    return AnalyticsState();
  }

  Future<void> loadAnalytics() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      // Load all analytics data in parallel for better performance
      final results = await Future.wait([
        _loadFinancialSummary(),
        _loadMonthlyData(),
        _loadPaymentSchedule(),
        _loadFinancialInsights(),
      ], eagerError: true);

      final financialSummary = results[0] as FinancialSummary?;
      final monthlyData = results[1] as List<MonthlyData>;
      final paymentSchedule = results[2] as List<PaymentSchedule>;
      final insights = results[3] as List<FinancialInsight>;

      state = state.copyWith(
        financialSummary: financialSummary,
        monthlyData: monthlyData,
        paymentSchedule: paymentSchedule,
        insights: insights,
        isLoading: false,
      );
    } catch (error) {
      state = state.copyWith(
        error: 'Error loading analytics: $error',
        isLoading: false,
      );
    }
  }

  Future<FinancialSummary?> _loadFinancialSummary() async {
    try {
      final response = await ApiService.get('/reports/financial-summary');
      
      if (response.data['success'] == true) {
        return FinancialSummary.fromJson(response.data['data']);
      } else {
        throw Exception('Failed to load financial summary: ${response.data['message']}');
      }
    } catch (error) {
      // If financial summary fails, we can't proceed with other data
      rethrow;
    }
  }

  Future<List<MonthlyData>> _loadMonthlyData() async {
    try {
      final response = await ApiService.get('/reports/monthly-data', queryParameters:{
        'period': '6months', // Last 6 months of data
      });
      
      if (response.data['success'] == true) {
        final data = response.data['data'] as List;
        return data.map((item) => MonthlyData.fromJson(item)).toList();
      } else {
        // If monthly data fails, return empty list but don't fail the entire load
        print('Failed to load monthly data: ${response.data['message']}');
        return [];
      }
    } catch (error) {
      // If monthly data fails, return empty list but don't fail the entire load
      print('Error loading monthly data: $error');
      return [];
    }
  }

  Future<List<PaymentSchedule>> _loadPaymentSchedule() async {
    try {
      final response = await ApiService.get('/reports/payment-schedule', queryParameters: {
        'status': 'all', // Get all payment statuses
        'limit': 12, // Limit to 12 payments
      });
      
      if (response.data['success'] == true) {
        final data = response.data['data'] as List;
        return data.map((item) => PaymentSchedule.fromJson(item)).toList();
      } else {
        // If payment schedule fails, return empty list but don't fail the entire load
        print('Failed to load payment schedule: ${response.data['message']}');
        return [];
      }
    } catch (error) {
      // If payment schedule fails, return empty list but don't fail the entire load
      print('Error loading payment schedule: $error');
      return [];
    }
  }

  Future<List<FinancialInsight>> _loadFinancialInsights() async {
    try {
      final response = await ApiService.get('/reports/financial-insights');
      
      if (response.data['success'] == true) {
        final data = response.data['data'] as List;
        return data.map((item) => FinancialInsight.fromJson(item)).toList();
      } else {
        // If insights fail, generate them based on available data
        print('Failed to load financial insights: ${response.data['message']}');
        return _generateFallbackInsights();
      }
    } catch (error) {
      // If insights fail, generate them based on available data
      print('Error loading financial insights: $error');
      return _generateFallbackInsights();
    }
  }

  List<FinancialInsight> _generateFallbackInsights() {
    final insights = <FinancialInsight>[];
    final summary = state.financialSummary;

    if (summary == null) {
      return insights;
    }

    // Repayment progress insight
    if (summary.repaymentProgress > 0.7) {
      insights.add(FinancialInsight(
        title: 'Great Repayment Progress!',
        description: 'You\'ve paid back ${(summary.repaymentProgress * 100).toStringAsFixed(0)}% of your total borrowed amount.',
        type: 'positive',
        icon: 'trending_up',
      ));
    } else if (summary.repaymentProgress > 0.3) {
      insights.add(FinancialInsight(
        title: 'Good Repayment Progress',
        description: 'You\'ve paid back ${(summary.repaymentProgress * 100).toStringAsFixed(0)}% of your total borrowed amount. Keep it up!',
        type: 'info',
        icon: 'trending_up',
      ));
    }

    // Savings insight
    if (summary.savingsFromOnTimePayments > 0) {
      insights.add(FinancialInsight(
        title: 'Savings from On-time Payments',
        description: 'By paying on time, you\'ve saved KSh ${summary.savingsFromOnTimePayments.toStringAsFixed(0)} in potential penalties.',
        type: 'positive',
        icon: 'savings',
      ));
    }

    // Active loans insight
    if (summary.activeLoans > 0) {
      insights.add(FinancialInsight(
        title: 'Active Loans',
        description: 'You have ${summary.activeLoans} active loan${summary.activeLoans > 1 ? 's' : ''}.',
        type: 'info',
        icon: 'payments',
      ));
    }

    // Completed loans insight
    if (summary.completedLoans > 0) {
      insights.add(FinancialInsight(
        title: 'Loan History',
        description: 'You\'ve successfully completed ${summary.completedLoans} loan${summary.completedLoans > 1 ? 's' : ''}.',
        type: 'positive',
        icon: 'check_circle',
      ));
    }

    // Upcoming payments insight
    final upcomingPayments = state.paymentSchedule.where((p) => p.status == 'due').length;
    if (upcomingPayments > 0) {
      insights.add(FinancialInsight(
        title: 'Upcoming Payments',
        description: 'You have $upcomingPayments payment${upcomingPayments > 1 ? 's' : ''} due soon.',
        type: 'warning',
        icon: 'schedule',
      ));
    }

    // Overdue payments insight
    final overduePayments = state.paymentSchedule.where((p) => p.status == 'overdue').length;
    if (overduePayments > 0) {
      insights.add(FinancialInsight(
        title: 'Overdue Payments',
        description: 'You have $overduePayments overdue payment${overduePayments > 1 ? 's' : ''}. Please make payments to avoid additional penalties.',
        type: 'warning',
        icon: 'warning',
      ));
    }

    // If no specific insights, provide general encouragement
    if (insights.isEmpty) {
      insights.add(FinancialInsight(
        title: 'Welcome to Your Financial Analytics',
        description: 'As you use our loan services, you\'ll see personalized insights and recommendations here.',
        type: 'info',
        icon: 'info',
      ));
    }

    return insights;
  }

  Future<void> refreshAnalytics() async {
    await loadAnalytics();
  }

  // Method to load specific data types individually if needed
  Future<void> loadMonthlyData() async {
    try {
      final monthlyData = await _loadMonthlyData();
      state = state.copyWith(monthlyData: monthlyData);
    } catch (error) {
      print('Error refreshing monthly data: $error');
    }
  }

  Future<void> loadPaymentSchedule() async {
    try {
      final paymentSchedule = await _loadPaymentSchedule();
      state = state.copyWith(paymentSchedule: paymentSchedule);
    } catch (error) {
      print('Error refreshing payment schedule: $error');
    }
  }

  Future<void> loadFinancialInsights() async {
    try {
      final insights = await _loadFinancialInsights();
      state = state.copyWith(insights: insights);
    } catch (error) {
      print('Error refreshing financial insights: $error');
    }
  }
}

final analyticsProvider = NotifierProvider<AnalyticsNotifier, AnalyticsState>(() {
  return AnalyticsNotifier();
});