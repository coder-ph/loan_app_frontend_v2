import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/features/dashboard/data/models/dashboard_models.dart';
import 'package:loan_app/shared/services/api_service.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';
import 'package:loan_app/features/auth/presentation/providers/auth_provider.dart'; // Add this

class DashboardState {
  final DashboardStats? stats;
  final List<LoanApplication> recentApplications;
  final bool isLoading;
  final String? error;
  final DateTime lastUpdated;

  DashboardState({
    this.stats,
    this.recentApplications = const [],
    this.isLoading = false,
    this.error,
    DateTime? lastUpdated,
  }) : lastUpdated = lastUpdated ?? DateTime.now();

  DashboardState copyWith({
    DashboardStats? stats,
    List<LoanApplication>? recentApplications,
    bool? isLoading,
    String? error,
    DateTime? lastUpdated,
  }) {
    return DashboardState(
      stats: stats ?? this.stats,
      recentApplications: recentApplications ?? this.recentApplications,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

class DashboardNotifier extends Notifier<DashboardState> {
  @override
  DashboardState build() {
    return DashboardState();
  }

  Future<void> loadDashboardData() async {
  state = state.copyWith(isLoading: true, error: null);
  
  try {
    print('🔄 Loading dashboard data...');
    
    // Get user role to determine which endpoints to call
    final authState = ref.read(authProvider);
    final user = authState.user;
    final isAdmin = user?.role == 'ADMIN';
    
    if (isAdmin) {
      // Don't load borrower dashboard data for admin
      // Admin should be redirected to /admin route
      print('⚠️ Admin user detected - not loading borrower dashboard data');
      state = state.copyWith(isLoading: false);
      return;
    }
    
    // Only load borrower data for borrower users
    final statsResponse = await ApiService.get('/users/dashboard');
    final applicationsResponse = await ApiService.get('/loan-applications?limit=5');
    
    print('📊 Stats response: ${statsResponse.data}');
    print('📊 Applications response: ${applicationsResponse.data}');
    
    if (statsResponse.data['success'] == true && applicationsResponse.data['success'] == true) {
      final stats = DashboardStats.fromJson(statsResponse.data['data']);
      
      final applicationsData = applicationsResponse.data['data'];
      List<dynamic> applicationsList;
      
      // Handle different response structures
      if (applicationsData is List) {
        applicationsList = applicationsData;
      } else if (applicationsData is Map && applicationsData.containsKey('applications')) {
        applicationsList = applicationsData['applications'];
      } else {
        applicationsList = [];
      }
      
      final applications = applicationsList
          .map((app) => LoanApplication.fromJson(app))
          .toList();
      
      print('✅ Dashboard data loaded:');
      print('   - Total Loans: ${stats.totalLoans}');
      print('   - Active Loans: ${stats.activeLoans}');
      print('   - Total Borrowed: ${stats.totalBorrowed}');
      print('   - Recent Applications: ${applications.length}');
      
      state = state.copyWith(
        stats: stats,
        recentApplications: applications,
        isLoading: false,
        lastUpdated: DateTime.now(),
      );
    } else {
      final error = 'Failed to load dashboard data: ${statsResponse.data['message'] ?? applicationsResponse.data['message']}';
      print('❌ $error');
      state = state.copyWith(
        error: error,
        isLoading: false,
      );
    }
  } catch (error) {
    print('❌ Error loading dashboard: $error');
    state = state.copyWith(
      error: 'Error loading dashboard: $error',
      isLoading: false,
    );
  }
}

  Future<void> refreshData() async {
    print('🔄 Refreshing dashboard data...');
    await loadDashboardData();
  }

  void markAsStale() {
    print('📝 Marking dashboard data as stale');
    state = state.copyWith(lastUpdated: DateTime.now().subtract(Duration(hours: 1)));
  }

  void updateStatsManually({
    int? activeLoans,
    double? totalBorrowed,
    double? totalPaid,
  }) {
    if (state.stats != null) {
      final currentStats = state.stats!;
      final newStats = DashboardStats(
        totalApplications: currentStats.totalApplications,
        totalLoans: currentStats.totalLoans,
        activeLoans: activeLoans ?? currentStats.activeLoans,
        totalBorrowed: totalBorrowed ?? currentStats.totalBorrowed,
        totalPaid: totalPaid ?? currentStats.totalPaid,
        remainingBalance: (totalBorrowed ?? currentStats.totalBorrowed) - 
                         (totalPaid ?? currentStats.totalPaid),
      );
      
      print('🔄 Manually updating dashboard stats:');
      print('   - Active Loans: $activeLoans');
      print('   - Total Borrowed: $totalBorrowed');
      print('   - Total Paid: $totalPaid');
      
      state = state.copyWith(
        stats: newStats,
        lastUpdated: DateTime.now(),
      );
    }
  }
}

final dashboardProvider = NotifierProvider<DashboardNotifier, DashboardState>(() {
  return DashboardNotifier();
});