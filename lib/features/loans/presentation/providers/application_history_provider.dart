import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/features/loans/data/models/application_history_models.dart';
import 'package:loan_app/shared/services/api_service.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';

class ApplicationHistoryState {
  final List<LoanApplication> applications;
  final PaginationInfo? pagination;
  final bool isLoading;
  final String? error;
  final String? filterStatus;
  final int currentPage;

  ApplicationHistoryState({
    this.applications = const [],
    this.pagination,
    this.isLoading = false,
    this.error,
    this.filterStatus,
    this.currentPage = 1,
  });

  ApplicationHistoryState copyWith({
    List<LoanApplication>? applications,
    PaginationInfo? pagination,
    bool? isLoading,
    String? error,
    String? filterStatus,
    int? currentPage,
  }) {
    return ApplicationHistoryState(
      applications: applications ?? this.applications,
      pagination: pagination ?? this.pagination,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      filterStatus: filterStatus ?? this.filterStatus,
      currentPage: currentPage ?? this.currentPage,
    );
  }
}

class ApplicationHistoryNotifier extends Notifier<ApplicationHistoryState> {
  @override
  ApplicationHistoryState build() {
    return ApplicationHistoryState();
  }

  Future<void> updateApplicationStatus(
    String applicationId,
    String newStatus, {
    double? proposedAmount,
    String? rejectionReason,
  }) async {
    state = state.copyWith(isLoading: true);
    
    try {
      final Map<String, dynamic> updateData = {
        'status': newStatus,
      };
      
      if (proposedAmount != null) {
        updateData['proposedAmount'] = proposedAmount;
      }
      
      if (rejectionReason != null) {
        updateData['rejectionReason'] = rejectionReason;
      }
      
      final response = await ApiService.patch(
        '/loan-applications/$applicationId/status', 
        data: updateData
      );
      
      if (response.data['success'] == true) {
        final updatedApplication = LoanApplication.fromJson(response.data['data']);
        
        final updatedApplications = state.applications.map((app) {
          if (app.id == applicationId) {
            return updatedApplication;
          }
          return app;
        }).toList();
        
        state = state.copyWith(
          applications: updatedApplications, 
          isLoading: false,
        );
        
      } else {
        throw Exception(response.data['message'] ?? 'Failed to update application status');
      }
      
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to update application status: $e',
      );
      rethrow;
    }
  }

  Future<void> loadApplications({String? status, int page = 1}) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final Map<String, dynamic> params = {
        'page': page,
        'limit': 10,
      };
      
      if (status != null && status != 'ALL') {
        params['status'] = status;
      }
      
      final response = await ApiService.get('/loan-applications', queryParameters: params);
      
      if (response.data['success'] == true) {
        final applicationResponse = ApplicationListResponse.fromJson(response.data['data']);
        
        state = state.copyWith(
          applications: applicationResponse.applications,
          pagination: applicationResponse.pagination,
          isLoading: false,
          filterStatus: status,
          currentPage: page,
        );
      } else {
        state = state.copyWith(
          error: 'Failed to load applications',
          isLoading: false,
        );
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error loading applications: $error',
        isLoading: false,
      );
    }
  }

  Future<void> refreshApplications() async {
    await loadApplications(status: state.filterStatus, page: state.currentPage);
  }

  Future<void> loadNextPage() async {
    if (state.pagination?.hasNext == true) {
      final nextPage = state.currentPage + 1;
      await loadApplications(status: state.filterStatus, page: nextPage);
    }
  }

  Future<void> setFilter(String? status) async {
    await loadApplications(status: status, page: 1);
  }

  Future<void> withdrawApplication(String applicationId) async {
    try {
      final response = await ApiService.delete('/loan-applications/$applicationId');
      
      if (response.data['success'] == true) {
        final updatedApplications = state.applications
            .where((app) => app.id != applicationId)
            .toList();
        
        state = state.copyWith(applications: updatedApplications);
      } else {
        throw Exception(response.data['message'] ?? 'Failed to withdraw application');
      }
    } catch (error) {
      throw Exception('Error withdrawing application: $error');
    }
  }

  Future<void> bulkUpdateApplications(
    List<String> applicationIds,
    String action, {
    double? proposedAmount,
    String? rejectionReason,
  }) async {
    state = state.copyWith(isLoading: true);
    
    try {
      final Map<String, dynamic> bulkData = {
        'applicationIds': applicationIds,
        'action': action,
      };
      
      if (proposedAmount != null) {
        bulkData['proposedAmount'] = proposedAmount;
      }
      
      if (rejectionReason != null) {
        bulkData['rejectionReason'] = rejectionReason;
      }
      
      final response = await ApiService.post(
        '/loan-applications/bulk-update', 
        data: bulkData
      );
      
      if (response.data['success'] == true) {
        final updatedApplicationsData = (response.data['data'] as List)
            .map((appJson) => LoanApplication.fromJson(appJson))
            .toList();
        
        final applicationMap = {for (var app in updatedApplicationsData) app.id: app};
        
        final updatedApplications = state.applications.map((app) {
          return applicationMap[app.id] ?? app;
        }).toList();
        
        state = state.copyWith(
          applications: updatedApplications,
          isLoading: false,
        );
      } else {
        throw Exception(response.data['message'] ?? 'Failed to bulk update applications');
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to bulk update applications: $e',
      );
      rethrow;
    }
  }
}

final applicationHistoryProvider = NotifierProvider<ApplicationHistoryNotifier, ApplicationHistoryState>(() {
  return ApplicationHistoryNotifier();
});