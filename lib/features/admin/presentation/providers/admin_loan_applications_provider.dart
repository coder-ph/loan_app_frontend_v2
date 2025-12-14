import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';
import 'package:loan_app/shared/services/api_service.dart';
import 'package:loan_app/features/dashboard/presentation/providers/dashboard_provider.dart';

class AdminLoanApplicationsState {
  final List<LoanApplication> applications;
  final bool isLoading;
  final String? error;
  final String? filterStatus;

  AdminLoanApplicationsState({
    this.applications = const [],
    this.isLoading = false,
    this.error,
    this.filterStatus,
  });

  AdminLoanApplicationsState copyWith({
    List<LoanApplication>? applications,
    bool? isLoading,
    String? error,
    String? filterStatus,
  }) {
    return AdminLoanApplicationsState(
      applications: applications ?? this.applications,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      filterStatus: filterStatus ?? this.filterStatus,
    );
  }
}

class AdminLoanApplicationsNotifier extends Notifier<AdminLoanApplicationsState> {
  @override
  AdminLoanApplicationsState build() {
    return AdminLoanApplicationsState();
  }

  Future<void> loadApplications({String? status}) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final Map<String, dynamic> params = {};
      
      if (status != null && status != 'ALL') {
        params['status'] = status;
      }
      
      print('🔄 Loading admin loan applications...');
      
      final response = await ApiService.get('/admin/loan-applications', queryParameters: params, );
      
      print('✅ Response status: ${response.statusCode}');
      print('📊 Full response: ${response.data}');
      
      // Check the overall structure
      if (response.data['success'] == true) {
        print('✅ API returned success: true');
        
        final data = response.data['data'];
        print('📦 Data section: $data');
        print('📦 Data type: ${data.runtimeType}');
        
        // Check different possible data structures
        if (data is List) {
          print('📋 Data is a List with ${data.length} items');
          final applications = data
              .map((appJson) {
                print('🔍 Processing application: $appJson');
                return LoanApplication.fromJson(appJson);
              })
              .toList();
          
          print('👥 Final applications: ${applications.length}');
          state = state.copyWith(
            applications: applications,
            isLoading: false,
            filterStatus: status,
          );
          
        } else if (data is Map) {
          print('📋 Data is a Map with keys: ${data.keys}');
          
          if (data.containsKey('applications')) {
            final applicationsList = data['applications'];
            print('📋 Applications list: $applicationsList');
            print('📋 Applications list type: ${applicationsList.runtimeType}');
            print('📋 Applications list length: ${applicationsList is List ? applicationsList.length : 'N/A'}');
            
            if (applicationsList is List) {
              final applications = applicationsList
                  .map((appJson) {
                    print('🔍 Processing application: $appJson');
                    return LoanApplication.fromJson(appJson);
                  })
                  .toList();
              
              print('👥 Final applications count: ${applications.length}');
              state = state.copyWith(
                applications: applications,
                isLoading: false,
                filterStatus: status,
              );
            } else {
              print('❌ Applications is not a List');
              state = state.copyWith(
                error: 'Unexpected data format: applications is not a list',
                isLoading: false,
              );
            }
          } else {
            print('❌ Data map does not contain "applications" key');
            state = state.copyWith(
              error: 'Unexpected response format: missing applications key',
              isLoading: false,
            );
          }
        } else {
          print('❌ Data is neither List nor Map');
          state = state.copyWith(
            error: 'Unexpected data format',
            isLoading: false,
          );
        }
      } else {
        print('❌ API returned success: false');
        print('❌ Message: ${response.data['message']}');
        state = state.copyWith(
          error: 'Failed to load applications: ${response.data['message']}',
          isLoading: false,
        );
      }
    } catch (error) {
      print('❌ Error loading applications: $error');
      print('❌ Stack trace: ${error.toString()}');
      state = state.copyWith(
        error: 'Error loading applications: $error',
        isLoading: false,
      );
    }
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
      '/admin/loan-applications/$applicationId/status', 
      data: updateData
    );
    
    if (response.data['success'] == true) {
      print('✅ Application $applicationId status updated to $newStatus');
      
      // Clear the current list
      state = state.copyWith(
        applications: [],
        isLoading: false,
      );
      
      // Refresh the applications list from server
      // This ensures we get the correct filtered list
      await loadApplications(status: state.filterStatus);
      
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

  Future<void> refreshApplications() async {
    await loadApplications(status: state.filterStatus);
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
} 

final adminLoanApplicationsProvider = NotifierProvider<AdminLoanApplicationsNotifier, AdminLoanApplicationsState>(() {
  return AdminLoanApplicationsNotifier();
});