import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/features/admin/data/models/admin_models.dart';
import 'package:loan_app/shared/models/user_model.dart';
import 'package:loan_app/shared/services/api_service.dart';

class AdminState {
  final bool isLoading;
  final String? error;
  final AdminStats? stats;
  final SystemHealth? systemHealth;
  final List<UserModel> users;
  final LoanPortfolio? loanPortfolio;
  final List<RecentActivity> recentActivities;
  final int currentUsersPage;
  final bool hasMoreUsers;
  final String? currentRoleFilter; // Add role filter state
  final String? currentSearchQuery; // Add search query state

  AdminState({
    this.isLoading = false,
    this.error,
    this.stats,
    this.systemHealth,
    this.users = const [],
    this.loanPortfolio,
    this.recentActivities = const [],
    this.currentUsersPage = 1,
    this.hasMoreUsers = true,
    this.currentRoleFilter,
    this.currentSearchQuery,
  });

  AdminState copyWith({
    bool? isLoading,
    String? error,
    AdminStats? stats,
    SystemHealth? systemHealth,
    List<UserModel>? users,
    LoanPortfolio? loanPortfolio,
    List<RecentActivity>? recentActivities,
    int? currentUsersPage,
    bool? hasMoreUsers,
    String? currentRoleFilter,
    String? currentSearchQuery,
  }) {
    return AdminState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      stats: stats ?? this.stats,
      systemHealth: systemHealth ?? this.systemHealth,
      users: users ?? this.users,
      loanPortfolio: loanPortfolio ?? this.loanPortfolio,
      recentActivities: recentActivities ?? this.recentActivities,
      currentUsersPage: currentUsersPage ?? this.currentUsersPage,
      hasMoreUsers: hasMoreUsers ?? this.hasMoreUsers,
      currentRoleFilter: currentRoleFilter ?? this.currentRoleFilter,
      currentSearchQuery: currentSearchQuery ?? this.currentSearchQuery,
    );
  }
}

class AdminNotifier extends Notifier<AdminState> {
  @override
  AdminState build() {
    return AdminState();
  }

  Future<void> loadAdminStats() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/admin/stats');
      
      if (response.data['success'] == true) {
        final stats = AdminStats.fromJson(response.data['data']);
        state = state.copyWith(
          isLoading: false,
          stats: stats,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load admin statistics',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading admin stats: $error',
      );
    }
  }

  Future<void> loadSystemHealth() async {
  state = state.copyWith(isLoading: true, error: null);
  
  try {
    print('🔄 Loading system health...');
    final response = await ApiService.get('/admin/system-health');
    
    print('📊 System health response: ${response.statusCode}');
    print('📊 System health data: ${response.data}');
    
    if (response.data['success'] == true) {
      final systemHealth = SystemHealth.fromJson(response.data['data']);
      state = state.copyWith(
        isLoading: false,
        systemHealth: systemHealth,
      );
      print('✅ System health loaded successfully');
    } else {
      print('❌ System health API returned error: ${response.data['message']}');
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load system health: ${response.data['message']}',
      );
    }
  } catch (error) {
    print('❌ Error loading system health: $error');
    state = state.copyWith(
      isLoading: false,
      error: 'Error loading system health: $error',
    );
  }
}

  Future<void> loadUsers({int page = 1, String? search, String? role}) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final Map<String, dynamic> params = {
        'page': page,
        'limit': 20,
      };
      
      if (search != null && search.isNotEmpty) {
        params['search'] = search;
      }
      
      if (role != null && role != 'ALL') {
        params['role'] = role;
      }
      
      final response = await ApiService.get('/admin/users', queryParameters: params, );
      
      if (response.data['success'] == true) {
        final userResponse = UserListResponse.fromJson(response.data['data']);
        
        state = state.copyWith(
          isLoading: false,
          users: page == 1 ? userResponse.users : [...state.users, ...userResponse.users],
          currentUsersPage: page,
          hasMoreUsers: page < userResponse.totalPages,
          currentRoleFilter: role,
          currentSearchQuery: search,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load users',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading users: $error',
      );
    }
  }

  Future<void> loadLoanPortfolio() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/admin/loan-portfolio');
      
      if (response.data['success'] == true) {
        final portfolio = LoanPortfolio.fromJson(response.data['data']);
        state = state.copyWith(
          isLoading: false,
          loanPortfolio: portfolio,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load loan portfolio',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading loan portfolio: $error',
      );
    }
  }

  Future<void> loadRecentActivities() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/admin/recent-activities');
      
      if (response.data['success'] == true) {
        final activities = (response.data['data'] as List)
            .map((activityJson) => RecentActivity.fromJson(activityJson))
            .toList();
        
        state = state.copyWith(
          isLoading: false,
          recentActivities: activities,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load recent activities',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading recent activities: $error',
      );
    }
  }

  Future<void> refreshAllData() async {
    await Future.wait([
      loadAdminStats(),
      loadSystemHealth(),
      loadUsers(page: 1),
      loadLoanPortfolio(),
      loadRecentActivities(),
    ]);
  }

  Future<bool> updateUserRole(String userId, String newRole) async {
    try {
      final response = await ApiService.patch(
        '/admin/users/$userId/role',
        data: {'role': newRole},
      );
      
      if (response.data['success'] == true) {
        final updatedUsers = state.users.map((user) {
          if (user.id == userId) {
            return UserModel(
              id: user.id,
              email: user.email,
              firstName: user.firstName,
              lastName: user.lastName,
              phone: user.phone,
              role: newRole,
              createdAt: user.createdAt,
              updatedAt: DateTime.now(),
            );
          }
          return user;
        }).toList();
        
        state = state.copyWith(users: updatedUsers);
        return true;
      }
      return false;
    } catch (error) {
      return false;
    }
  }

  Future<bool> deactivateUser(String userId) async {
    try {
      final response = await ApiService.patch('/admin/users/$userId/deactivate');
      return response.data['success'] == true;
    } catch (error) {
      return false;
    }
  }

  Future<bool> activateUser(String userId) async {
    try {
      final response = await ApiService.patch('/admin/users/$userId/activate');
      return response.data['success'] == true;
    } catch (error) {
      return false;
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  void resetState() {
    state = AdminState();
  }

  // New method to apply role filter
  void applyRoleFilter(String role) {
    loadUsers(page: 1, role: role, search: state.currentSearchQuery);
  }

  // New method to clear all filters
  void clearFilters() {
    loadUsers(page: 1);
  }
}

final adminProvider = NotifierProvider<AdminNotifier, AdminState>(() {
  return AdminNotifier();
});