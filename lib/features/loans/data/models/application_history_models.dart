import 'loan_application_models.dart';

class ApplicationListResponse {
  final List<LoanApplication> applications;
  final PaginationInfo pagination;

  ApplicationListResponse({
    required this.applications,
    required this.pagination,
  });

  factory ApplicationListResponse.fromJson(Map<String, dynamic> json) {
    final applications = (json['applications'] as List)
        .map((app) => LoanApplication.fromJson(app))
        .toList();
    
    final pagination = PaginationInfo.fromJson(json['pagination']);
    
    return ApplicationListResponse(
      applications: applications,
      pagination: pagination,
    );
  }
}

class PaginationInfo {
  final int currentPage;
  final int totalPages;
  final int totalApplications;
  final bool hasNext;
  final bool hasPrev;

  PaginationInfo({
    required this.currentPage,
    required this.totalPages,
    required this.totalApplications,
    required this.hasNext,
    required this.hasPrev,
  });

  factory PaginationInfo.fromJson(Map<String, dynamic> json) {
    return PaginationInfo(
      currentPage: json['currentPage'] ?? 1,
      totalPages: json['totalPages'] ?? 1,
      totalApplications: json['totalApplications'] ?? 0,
      hasNext: json['hasNext'] ?? false,
      hasPrev: json['hasPrev'] ?? false,
    );
  }
}