
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/features/loans_advanced/data/models/provider_models.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';
import 'package:loan_app/shared/services/api_service.dart';

class ProviderState {
  final bool isLoading;
  final String? error;
  final ProviderStats? stats;
  final ProviderPerformance? performance;
  final ProviderSettings? settings;
  final List<LoanApplication> applications;
  final List<CommissionRecord> commissions;
  final List<String> selectedApplications;
  final int currentApplicationsPage;
  final bool hasMoreApplications;

  ProviderState({
    this.isLoading = false,
    this.error,
    this.stats,
    this.performance,
    this.settings,
    this.applications = const [],
    this.commissions = const [],
    this.selectedApplications = const [],
    this.currentApplicationsPage = 1,
    this.hasMoreApplications = true,
  });

  ProviderState copyWith({
    bool? isLoading,
    String? error,
    ProviderStats? stats,
    ProviderPerformance? performance,
    ProviderSettings? settings,
    List<LoanApplication>? applications,
    List<CommissionRecord>? commissions,
    List<String>? selectedApplications,
    int? currentApplicationsPage,
    bool? hasMoreApplications,
  }) {
    return ProviderState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      stats: stats ?? this.stats,
      performance: performance ?? this.performance,
      settings: settings ?? this.settings,
      applications: applications ?? this.applications,
      commissions: commissions ?? this.commissions,
      selectedApplications: selectedApplications ?? this.selectedApplications,
      currentApplicationsPage: currentApplicationsPage ?? this.currentApplicationsPage,
      hasMoreApplications: hasMoreApplications ?? this.hasMoreApplications,
    );
  }
}

class ProviderNotifier extends Notifier<ProviderState> {
  @override
  ProviderState build() {
    return ProviderState();
  }

  ApplicationDetail? _currentApplicationDetail;

ApplicationDetail? get currentApplicationDetail => _currentApplicationDetail;

Future<ApplicationDetail?> loadApplicationDetail(String applicationId) async {
  state = state.copyWith(isLoading: true, error: null);
  
  try {
    final response = await ApiService.get('/provider/applications/$applicationId/detail');
    
    if (response.data['success'] == true) {
      final applicationDetail = ApplicationDetail.fromJson(response.data['data']);
      _currentApplicationDetail = applicationDetail;
      
      state = state.copyWith(isLoading: false);
      return applicationDetail;
    } else {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load application details',
      );
      return null;
    }
  } catch (error) {
    state = state.copyWith(
      isLoading: false,
      error: 'Error loading application details: $error',
    );
    return null;
  }
}

Future<bool> addApplicationComment({
  required String applicationId,
  required String comment,
  bool isInternal = true,
}) async {
  state = state.copyWith(isLoading: true, error: null);
  
  try {
    final response = await ApiService.post(
      '/provider/applications/$applicationId/comments',
      data: {
        'comment': comment,
        'isInternal': isInternal,
      },
    );
    
    if (response.data['success'] == true) {
      // Reload application details to get the updated comments
      await loadApplicationDetail(applicationId);
      return true;
    } else {
      state = state.copyWith(
        isLoading: false,
        error: response.data['message'] ?? 'Failed to add comment',
      );
      return false;
    }
  } catch (error) {
    state = state.copyWith(
      isLoading: false,
      error: 'Error adding comment: $error',
    );
    return false;
  }
}

Future<List<ApplicationHistory>> loadApplicationHistory(String applicationId) async {
  try {
    final response = await ApiService.get('/provider/applications/$applicationId/history');
    
    if (response.data['success'] == true) {
      return (response.data['data'] as List)
          .map((history) => ApplicationHistory.fromJson(history))
          .toList();
    }
    return [];
  } catch (error) {
    print('Error loading application history: $error');
    return [];
  }
}

Future<Map<String, dynamic>?> loadApplicantInfo(String userId) async {
  try {
    final response = await ApiService.get('/provider/applicants/$userId');
    
    if (response.data['success'] == true) {
      return response.data['data'];
    }
    return null;
  } catch (error) {
    print('Error loading applicant info: $error');
    return null;
  }
}

void clearCurrentApplicationDetail() {
  _currentApplicationDetail = null;
}

  Future<void> loadProviderStats() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/provider/stats');
      
      if (response.data['success'] == true) {
        final stats = ProviderStats.fromJson(response.data['data']);
        state = state.copyWith(
          isLoading: false,
          stats: stats,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load provider statistics',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading provider stats: $error',
      );
    }
  }

  Future<void> loadProviderPerformance() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/provider/performance');
      
      if (response.data['success'] == true) {
        final performance = ProviderPerformance.fromJson(response.data['data']);
        state = state.copyWith(
          isLoading: false,
          performance: performance,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load provider performance',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading provider performance: $error',
      );
    }
  }

  Future<void> loadApplications({int page = 1, String? status}) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final Map<String, dynamic> params = {
        'page': page,
        'limit': 20,
      };
      
      if (status != null && status != 'ALL') {
        params['status'] = status;
      }
      
      final response = await ApiService.get('/provider/applications', queryParameters: params);
      
      if (response.data['success'] == true) {
        final applications = (response.data['data']['applications'] as List)
            .map((app) => LoanApplication.fromJson(app))
            .toList();
        
        state = state.copyWith(
          isLoading: false,
          applications: page == 1 ? applications : [...state.applications, ...applications],
          currentApplicationsPage: page,
          hasMoreApplications: page < (response.data['data']['totalPages'] ?? 1),
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load applications',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading applications: $error',
      );
    }
  }

  Future<void> loadCommissions({int page = 1}) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/provider/commissions', queryParameters: {
        'page': page,
        'limit': 20,
      });
      
      if (response.data['success'] == true) {
        final commissions = (response.data['data']['commissions'] as List)
            .map((commission) => CommissionRecord.fromJson(commission))
            .toList();
        
        state = state.copyWith(
          isLoading: false,
          commissions: commissions,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load commissions',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading commissions: $error',
      );
    }
  }

  Future<void> loadProviderSettings() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/provider/settings');
      
      if (response.data['success'] == true) {
        final settings = ProviderSettings.fromJson(response.data['data']);
        state = state.copyWith(
          isLoading: false,
          settings: settings,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load provider settings',
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error loading provider settings: $error',
      );
    }
  }

  Future<bool> updateProviderSettings(ProviderSettings newSettings) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.put(
        '/provider/settings',
        data: newSettings.toJson(),
      );
      
      if (response.data['success'] == true) {
        state = state.copyWith(
          isLoading: false,
          settings: newSettings,
        );
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to update settings',
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error updating settings: $error',
      );
      return false;
    }
  }

  Future<bool> processBulkAction(BulkActionRequest request) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.post(
        '/provider/applications/bulk-action',
        data: request.toJson(),
      );
      
      if (response.data['success'] == true) {
        // Reload applications to reflect changes
        await loadApplications(page: 1);
        // Clear selected applications
        state = state.copyWith(selectedApplications: []);
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.data['message'] ?? 'Failed to process bulk action',
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error processing bulk action: $error',
      );
      return false;
    }
  }

  void toggleApplicationSelection(String applicationId) {
    final selected = List<String>.from(state.selectedApplications);
    
    if (selected.contains(applicationId)) {
      selected.remove(applicationId);
    } else {
      selected.add(applicationId);
    }
    
    state = state.copyWith(selectedApplications: selected);
  }

  void selectAllApplications() {
    final allIds = state.applications.map((app) => app.id).toList();
    state = state.copyWith(selectedApplications: allIds);
  }

  void clearSelection() {
    state = state.copyWith(selectedApplications: []);
  }

  Future<bool> reviewApplication({
    required String applicationId,
    required String action, 
    double? proposedAmount,
    String? rejectionReason,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final Map<String, dynamic> data = {
        'action': action,
      };
      
      if (action == 'AMEND' && proposedAmount != null) {
        data['proposedAmount'] = proposedAmount;
      }
      
      if (action == 'REJECT' && rejectionReason != null) {
        data['rejectionReason'] = rejectionReason;
      }
      
      final response = await ApiService.post(
        '/provider/applications/$applicationId/review',
        data: data,
      );
      
      if (response.data['success'] == true) {
        
        await loadApplications(page: state.currentApplicationsPage);
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.data['message'] ?? 'Failed to review application',
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error reviewing application: $error',
      );
      return false;
    }
  }

  Future<void> refreshAllData() async {
    await Future.wait([
      loadProviderStats(),
      loadProviderPerformance(),
      loadApplications(page: 1),
      loadCommissions(),
      loadProviderSettings(),
    ]);
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  void resetState() {
    state = ProviderState();
  }
}

final providerProvider = NotifierProvider<ProviderNotifier, ProviderState>(() {
  return ProviderNotifier();
});