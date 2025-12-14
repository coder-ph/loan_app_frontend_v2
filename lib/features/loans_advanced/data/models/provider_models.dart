import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';

class ProviderStats {
  final double totalCommission;
  final int activeLoans;
  final int pendingApplications;
  final double disbursementAmount;
  final double monthlyCommission;
  final double approvalRate;
  final double portfolioValue;
  final double defaultRate;
  final int totalApplications;

  ProviderStats({
    required this.totalCommission,
    required this.activeLoans,
    required this.pendingApplications,
    required this.disbursementAmount,
    required this.monthlyCommission,
    required this.approvalRate,
    required this.portfolioValue,
    required this.defaultRate,
    required this.totalApplications,
  });

  factory ProviderStats.fromJson(Map<String, dynamic> json) {
    return ProviderStats(
      totalCommission: (json['totalCommission'] ?? 0).toDouble(),
      activeLoans: json['activeLoans'] ?? 0,
      pendingApplications: json['pendingApplications'] ?? 0,
      disbursementAmount: (json['disbursementAmount'] ?? 0).toDouble(),
      monthlyCommission: (json['monthlyCommission'] ?? 0).toDouble(),
      approvalRate: (json['approvalRate'] ?? 0).toDouble(),
      portfolioValue: (json['portfolioValue'] ?? 0).toDouble(),
      defaultRate: (json['defaultRate'] ?? 0).toDouble(),
      totalApplications: json['totalApplications'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalCommission': totalCommission,
      'activeLoans': activeLoans,
      'pendingApplications': pendingApplications,
      'disbursementAmount': disbursementAmount,
      'monthlyCommission': monthlyCommission,
      'approvalRate': approvalRate,
      'portfolioValue': portfolioValue,
      'defaultRate': defaultRate,
      'totalApplications': totalApplications,
    };
  }
}

class ProviderPerformance {
  final double approvalRate;
  final double averageProcessingTime;
  final int totalApplications;
  final int completedApplications;
  final double monthlyCommission;
  final double quarterlyCommission;
  final double averageLoanSize;
  final int totalApplicationsProcessed;

  ProviderPerformance({
    required this.approvalRate,
    required this.averageProcessingTime,
    required this.totalApplications,
    required this.completedApplications,
    required this.monthlyCommission,
    required this.quarterlyCommission,
    required this.averageLoanSize,
    required this.totalApplicationsProcessed,
  });

  factory ProviderPerformance.fromJson(Map<String, dynamic> json) {
    return ProviderPerformance(
      approvalRate: (json['approvalRate'] ?? 0).toDouble(),
      averageProcessingTime: (json['averageProcessingTime'] ?? 0).toDouble(),
      totalApplications: json['totalApplications'] ?? 0,
      completedApplications: json['completedApplications'] ?? 0,
      monthlyCommission: (json['monthlyCommission'] ?? 0).toDouble(), 
      quarterlyCommission: (json['quarterlyCommission'] ?? 0).toDouble(), 
      averageLoanSize: (json['averageLoanSize'] ?? 0).toDouble(), 
      totalApplicationsProcessed: json['totalApplicationsProcessed'] ?? 0, 
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'approvalRate': approvalRate,
      'averageProcessingTime': averageProcessingTime,
      'totalApplications': totalApplications,
      'completedApplications': completedApplications,
      'monthlyCommission': monthlyCommission,
      'quarterlyCommission': quarterlyCommission,
      'averageLoanSize': averageLoanSize,
      'totalApplicationsProcessed': totalApplicationsProcessed,
    };
  }
}

class ProviderSettings {
  final bool emailNotifications;
  final bool smsNotifications;
  final double commissionRate;
  final String paymentMethod;
  final int minLoanAmount;
  final int maxLoanAmount;
  final List<int> allowedTerms;
  final bool autoApproveSmallLoans;
  final double autoApproveThreshold;
  final String workingHoursStart;
  final String workingHoursEnd;

  ProviderSettings({
    required this.emailNotifications,
    required this.smsNotifications,
    required this.commissionRate,
    required this.paymentMethod,
    this.minLoanAmount = 1000,
    this.maxLoanAmount = 500000,
    this.allowedTerms = const [3, 6, 12, 24],
    this.autoApproveSmallLoans = false,
    this.autoApproveThreshold = 50000,
    this.workingHoursStart = '09:00',
    this.workingHoursEnd = '17:00',
  });

  factory ProviderSettings.fromJson(Map<String, dynamic> json) {
    return ProviderSettings(
      emailNotifications: json['emailNotifications'] ?? true,
      smsNotifications: json['smsNotifications'] ?? true,
      commissionRate: (json['commissionRate'] ?? 0.1).toDouble(),
      paymentMethod: json['paymentMethod'] ?? 'bank_transfer',
      minLoanAmount: json['minLoanAmount'] ?? 1000,
      maxLoanAmount: json['maxLoanAmount'] ?? 500000,
      allowedTerms: (json['allowedTerms'] as List<dynamic>? ?? [3, 6, 12, 24])
          .map((e) => e as int)
          .toList(),
      autoApproveSmallLoans: json['autoApproveSmallLoans'] ?? false,
      autoApproveThreshold: (json['autoApproveThreshold'] ?? 50000).toDouble(),
      workingHoursStart: json['workingHoursStart'] ?? '09:00',
      workingHoursEnd: json['workingHoursEnd'] ?? '17:00',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'emailNotifications': emailNotifications,
      'smsNotifications': smsNotifications,
      'commissionRate': commissionRate,
      'paymentMethod': paymentMethod,
      'minLoanAmount': minLoanAmount,
      'maxLoanAmount': maxLoanAmount,
      'allowedTerms': allowedTerms,
      'autoApproveSmallLoans': autoApproveSmallLoans,
      'autoApproveThreshold': autoApproveThreshold,
      'workingHoursStart': workingHoursStart,
      'workingHoursEnd': workingHoursEnd,
    };
  }

  ProviderSettings copyWith({
    bool? emailNotifications,
    bool? smsNotifications,
    double? commissionRate,
    String? paymentMethod,
    int? minLoanAmount,
    int? maxLoanAmount,
    List<int>? allowedTerms,
    bool? autoApproveSmallLoans,
    double? autoApproveThreshold,
    String? workingHoursStart,
    String? workingHoursEnd,
  }) {
    return ProviderSettings(
      emailNotifications: emailNotifications ?? this.emailNotifications,
      smsNotifications: smsNotifications ?? this.smsNotifications,
      commissionRate: commissionRate ?? this.commissionRate,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      minLoanAmount: minLoanAmount ?? this.minLoanAmount,
      maxLoanAmount: maxLoanAmount ?? this.maxLoanAmount,
      allowedTerms: allowedTerms ?? this.allowedTerms,
      autoApproveSmallLoans: autoApproveSmallLoans ?? this.autoApproveSmallLoans,
      autoApproveThreshold: autoApproveThreshold ?? this.autoApproveThreshold,
      workingHoursStart: workingHoursStart ?? this.workingHoursStart,
      workingHoursEnd: workingHoursEnd ?? this.workingHoursEnd,
    );
  }
}

class CommissionRecord {
  final String id;
  final double amount;
  final String loanId;
  final DateTime date;
  final String status;
  final String type;

  CommissionRecord({
    required this.id,
    required this.amount,
    required this.loanId,
    required this.date,
    required this.status,
    required this.type,
  });

  factory CommissionRecord.fromJson(Map<String, dynamic> json) {
    return CommissionRecord(
      id: json['id'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      loanId: json['loanId'] ?? '',
      date: DateTime.parse(json['date'] ?? DateTime.now().toIso8601String()),
      status: json['status'] ?? 'pending',
      type: json['type'] ?? 'commission',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'loanId': loanId,
      'date': date.toIso8601String(),
      'status': status,
      'type': type,
    };
  }

  String get formattedAmount => 'KSh ${amount.toStringAsFixed(0)}';
  String get formattedDate => '${date.day}/${date.month}/${date.year}';
  
  Color get statusColor {
    switch (status.toLowerCase()) {
      case 'paid':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'failed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String get typeDisplay {
    switch (type.toLowerCase()) {
      case 'commission':
        return 'Commission';
      case 'referral':
        return 'Referral Bonus';
      case 'bonus':
        return 'Performance Bonus';
      default:
        return type;
    }
  }
}

class DisbursementResponse {
  final String id;
  final String loanId;
  final double amount;
  final String status;
  final DateTime disbursementDate;
  final String? transactionId;

  DisbursementResponse({
    required this.id,
    required this.loanId,
    required this.amount,
    required this.status,
    required this.disbursementDate,
    this.transactionId,
  });

  factory DisbursementResponse.fromJson(Map<String, dynamic> json) {
    return DisbursementResponse(
      id: json['id'] ?? '',
      loanId: json['loanId'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      status: json['status'] ?? 'pending',
      disbursementDate: DateTime.parse(json['disbursementDate'] ?? DateTime.now().toIso8601String()),
      transactionId: json['transactionId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'loanId': loanId,
      'amount': amount,
      'status': status,
      'disbursementDate': disbursementDate.toIso8601String(),
      'transactionId': transactionId,
    };
  }
}

class FinancialSummary {
  final double totalRevenue;
  final double totalCommission;
  final int totalLoans;
  final double averageLoanAmount;
  final double collectionRate;

  FinancialSummary({
    required this.totalRevenue,
    required this.totalCommission,
    required this.totalLoans,
    required this.averageLoanAmount,
    required this.collectionRate,
  });

  factory FinancialSummary.fromJson(Map<String, dynamic> json) {
    return FinancialSummary(
      totalRevenue: (json['totalRevenue'] ?? 0).toDouble(),
      totalCommission: (json['totalCommission'] ?? 0).toDouble(),
      totalLoans: json['totalLoans'] ?? 0,
      averageLoanAmount: (json['averageLoanAmount'] ?? 0).toDouble(),
      collectionRate: (json['collectionRate'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalRevenue': totalRevenue,
      'totalCommission': totalCommission,
      'totalLoans': totalLoans,
      'averageLoanAmount': averageLoanAmount,
      'collectionRate': collectionRate,
    };
  }
}

class AnalyticsData {
  final List<PerformanceMetric> performanceMetrics;
  final List<RevenueData> revenueData;

  AnalyticsData({
    required this.performanceMetrics,
    required this.revenueData,
  });

  factory AnalyticsData.fromJson(Map<String, dynamic> json) {
    return AnalyticsData(
      performanceMetrics: (json['performanceMetrics'] as List? ?? [])
          .map((e) => PerformanceMetric.fromJson(e))
          .toList(),
      revenueData: (json['revenueData'] as List? ?? [])
          .map((e) => RevenueData.fromJson(e))
          .toList(),
    );
  }
}

class PerformanceMetric {
  final String period;
  final double value;

  PerformanceMetric({required this.period, required this.value});

  factory PerformanceMetric.fromJson(Map<String, dynamic> json) {
    return PerformanceMetric(
      period: json['period'] ?? '',
      value: (json['value'] ?? 0).toDouble(),
    );
  }
}

class RevenueData {
  final String period;
  final double revenue;

  RevenueData({required this.period, required this.revenue});

  factory RevenueData.fromJson(Map<String, dynamic> json) {
    return RevenueData(
      period: json['period'] ?? '',
      revenue: (json['revenue'] ?? 0).toDouble(),
    );
  }
}

class TransactionReport {
  final String id;
  final String type;
  final double amount;
  final DateTime date;
  final String status;

  TransactionReport({
    required this.id,
    required this.type,
    required this.amount,
    required this.date,
    required this.status,
  });

  factory TransactionReport.fromJson(Map<String, dynamic> json) {
    return TransactionReport(
      id: json['id'] ?? '',
      type: json['type'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      date: DateTime.parse(json['date'] ?? DateTime.now().toIso8601String()),
      status: json['status'] ?? '',
    );
  }
}

class BulkActionRequest {
  final List<String> applicationIds;
  final String action; 
  final double? proposedAmount; 
  final String? rejectionReason; 

  BulkActionRequest({
    required this.applicationIds,
    required this.action,
    this.proposedAmount,
    this.rejectionReason,
  });

  Map<String, dynamic> toJson() {
    return {
      'applicationIds': applicationIds,
      'action': action,
      'proposedAmount': proposedAmount,
      'rejectionReason': rejectionReason,
    };
  }
}

class DisbursementRequest {
  final String loanId;
  final double amount;
  final String paymentMethod;
  final String? transactionReference;

  DisbursementRequest({
    required this.loanId,
    required this.amount,
    required this.paymentMethod,
    this.transactionReference,
  });

  Map<String, dynamic> toJson() {
    return {
      'loanId': loanId,
      'amount': amount,
      'paymentMethod': paymentMethod,
      'transactionReference': transactionReference,
    };
  }
}

class BatchDisbursementRequest {
  final List<String> loanIds;
  final String paymentMethod;
  final DateTime disbursementDate;

  BatchDisbursementRequest({
    required this.loanIds,
    required this.paymentMethod,
    required this.disbursementDate,
  });

  Map<String, dynamic> toJson() {
    return {
      'loanIds': loanIds,
      'paymentMethod': paymentMethod,
      'disbursementDate': disbursementDate.toIso8601String(),
    };
  }
}

class ApplicationComment {
  final String id;
  final String applicationId;
  final String authorId;
  final String authorName;
  final String comment;
  final DateTime createdAt;
  final bool isInternal;

  ApplicationComment({
    required this.id,
    required this.applicationId,
    required this.authorId,
    required this.authorName,
    required this.comment,
    required this.createdAt,
    this.isInternal = true,
  });

  factory ApplicationComment.fromJson(Map<String, dynamic> json) {
    return ApplicationComment(
      id: json['id'] ?? '',
      applicationId: json['applicationId'] ?? '',
      authorId: json['authorId'] ?? '',
      authorName: json['authorName'] ?? '',
      comment: json['comment'] ?? '',
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      isInternal: json['isInternal'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'applicationId': applicationId,
      'comment': comment,
      'isInternal': isInternal,
    };
  }

  String get formattedTime {
    final now = DateTime.now();
    final difference = now.difference(createdAt);
    
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }
}

class ApplicationHistory {
  final String id;
  final String applicationId;
  final String action;
  final String performedBy;
  final String? previousStatus;
  final String? newStatus;
  final String? notes;
  final DateTime createdAt;
  final Map<String, dynamic>? metadata;

  ApplicationHistory({
    required this.id,
    required this.applicationId,
    required this.action,
    required this.performedBy,
    this.previousStatus,
    this.newStatus,
    this.notes,
    required this.createdAt,
    this.metadata,
  });

  factory ApplicationHistory.fromJson(Map<String, dynamic> json) {
    return ApplicationHistory(
      id: json['id'] ?? '',
      applicationId: json['applicationId'] ?? '',
      action: json['action'] ?? '',
      performedBy: json['performedBy'] ?? '',
      previousStatus: json['previousStatus'],
      newStatus: json['newStatus'],
      notes: json['notes'],
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      metadata: json['metadata'] != null ? Map<String, dynamic>.from(json['metadata']) : null,
    );
  }

  String get actionDisplay {
    switch (action) {
      case 'SUBMITTED':
        return 'Application Submitted';
      case 'REVIEWED':
        return 'Application Reviewed';
      case 'APPROVED':
        return 'Application Approved';
      case 'REJECTED':
        return 'Application Rejected';
      case 'AMENDED':
        return 'Application Amended';
      case 'COMMENT_ADDED':
        return 'Comment Added';
      case 'STATUS_CHANGED':
        return 'Status Changed';
      default:
        return action;
    }
  }

  String get formattedTime {
    final now = DateTime.now();
    final difference = now.difference(createdAt);
    
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }
}

class ApplicationDetail {
  final LoanApplication application;
  final List<ApplicationComment> comments;
  final List<ApplicationHistory> history;
  final Map<String, dynamic>? applicantInfo;

  ApplicationDetail({
    required this.application,
    required this.comments,
    required this.history,
    this.applicantInfo,
  });

  factory ApplicationDetail.fromJson(Map<String, dynamic> json) {
    return ApplicationDetail(
      application: LoanApplication.fromJson(json['application']),
      comments: (json['comments'] as List? ?? [])
          .map((comment) => ApplicationComment.fromJson(comment))
          .toList(),
      history: (json['history'] as List? ?? [])
          .map((history) => ApplicationHistory.fromJson(history))
          .toList(),
      applicantInfo: json['applicantInfo'] != null 
          ? Map<String, dynamic>.from(json['applicantInfo'])
          : null,
    );
  }
}