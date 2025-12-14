
import 'package:flutter/material.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';
import 'package:loan_app/features/loans/data/models/loan_models.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';

class ProviderStats {
  final int totalApplications;
  final int pendingApplications;
  final int approvedApplications;
  final int rejectedApplications;
  final double totalLoanAmount;
  final double totalCommission;
  final double monthlyCommission;
  final int activeLoans;
  final int overdueLoans;
  final double portfolioValue;

  ProviderStats({
    required this.totalApplications,
    required this.pendingApplications,
    required this.approvedApplications,
    required this.rejectedApplications,
    required this.totalLoanAmount,
    required this.totalCommission,
    required this.monthlyCommission,
    required this.activeLoans,
    required this.overdueLoans,
    required this.portfolioValue,
  });

  factory ProviderStats.fromJson(Map<String, dynamic> json) {
    return ProviderStats(
      totalApplications: json['totalApplications'] ?? 0,
      pendingApplications: json['pendingApplications'] ?? 0,
      approvedApplications: json['approvedApplications'] ?? 0,
      rejectedApplications: json['rejectedApplications'] ?? 0,
      totalLoanAmount: (json['totalLoanAmount'] ?? 0).toDouble(),
      totalCommission: (json['totalCommission'] ?? 0).toDouble(),
      monthlyCommission: (json['monthlyCommission'] ?? 0).toDouble(),
      activeLoans: json['activeLoans'] ?? 0,
      overdueLoans: json['overdueLoans'] ?? 0,
      portfolioValue: (json['portfolioValue'] ?? 0).toDouble(),
    );
  }

  double get approvalRate => totalApplications > 0 ? (approvedApplications / totalApplications) * 100 : 0;
  double get defaultRate => activeLoans > 0 ? (overdueLoans / activeLoans) * 100 : 0;
}

class CommissionRecord {
  final String id;
  final double amount;
  final String loanId;
  final String applicationId;
  final String userId;
  final String type; 
  final DateTime earnedAt;
  final String status; 

  CommissionRecord({
    required this.id,
    required this.amount,
    required this.loanId,
    required this.applicationId,
    required this.userId,
    required this.type,
    required this.earnedAt,
    required this.status,
  });

  factory CommissionRecord.fromJson(Map<String, dynamic> json) {
    return CommissionRecord(
      id: json['id'],
      amount: (json['amount'] ?? 0).toDouble(),
      loanId: json['loanId'],
      applicationId: json['applicationId'],
      userId: json['userId'],
      type: json['type'] ?? 'APPROVAL',
      earnedAt: DateTime.parse(json['earnedAt']),
      status: json['status'] ?? 'PENDING',
    );
  }

  String get typeDisplay {
    switch (type) {
      case 'APPROVAL':
        return 'Approval Commission';
      case 'DISBURSEMENT':
        return 'Disbursement Commission';
      case 'REPAYMENT':
        return 'Repayment Commission';
      default:
        return type;
    }
  }

  Color get statusColor {
    switch (status) {
      case 'PAID':
        return Colors.green;
      case 'PENDING':
        return Colors.orange;
      case 'CANCELLED':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String get formattedAmount => 'KSh ${amount.toStringAsFixed(0)}';
  String get formattedDate => '${earnedAt.day}/${earnedAt.month}/${earnedAt.year}';
}

class ProviderPerformance {
  final double totalCommission;
  final double monthlyCommission;
  final double quarterlyCommission;
  final int totalApplicationsProcessed;
  final double approvalRate;
  final double defaultRate;
  final double averageLoanSize;
  final Map<String, double> commissionByMonth;
  final Map<String, int> applicationsByStatus;

  ProviderPerformance({
    required this.totalCommission,
    required this.monthlyCommission,
    required this.quarterlyCommission,
    required this.totalApplicationsProcessed,
    required this.approvalRate,
    required this.defaultRate,
    required this.averageLoanSize,
    required this.commissionByMonth,
    required this.applicationsByStatus,
  });

  factory ProviderPerformance.fromJson(Map<String, dynamic> json) {
    return ProviderPerformance(
      totalCommission: (json['totalCommission'] ?? 0).toDouble(),
      monthlyCommission: (json['monthlyCommission'] ?? 0).toDouble(),
      quarterlyCommission: (json['quarterlyCommission'] ?? 0).toDouble(),
      totalApplicationsProcessed: json['totalApplicationsProcessed'] ?? 0,
      approvalRate: (json['approvalRate'] ?? 0).toDouble(),
      defaultRate: (json['defaultRate'] ?? 0).toDouble(),
      averageLoanSize: (json['averageLoanSize'] ?? 0).toDouble(),
      commissionByMonth: Map<String, double>.from(json['commissionByMonth'] ?? {}),
      applicationsByStatus: Map<String, int>.from(json['applicationsByStatus'] ?? {}),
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

class ProviderSettings {
  final double commissionRate;
  final int maxLoanAmount;
  final int minLoanAmount;
  final List<int> allowedTerms;
  final bool autoApproveSmallLoans;
  final double autoApproveThreshold;
  final bool emailNotifications;
  final bool smsNotifications;
  final String workingHoursStart;
  final String workingHoursEnd;

  ProviderSettings({
    required this.commissionRate,
    required this.maxLoanAmount,
    required this.minLoanAmount,
    required this.allowedTerms,
    required this.autoApproveSmallLoans,
    required this.autoApproveThreshold,
    required this.emailNotifications,
    required this.smsNotifications,
    required this.workingHoursStart,
    required this.workingHoursEnd,
  });

  factory ProviderSettings.fromJson(Map<String, dynamic> json) {
    return ProviderSettings(
      commissionRate: (json['commissionRate'] ?? 0.05).toDouble(),
      maxLoanAmount: json['maxLoanAmount'] ?? 500000,
      minLoanAmount: json['minLoanAmount'] ?? 1000,
      allowedTerms: List<int>.from(json['allowedTerms'] ?? [3, 6, 12, 18, 24]),
      autoApproveSmallLoans: json['autoApproveSmallLoans'] ?? false,
      autoApproveThreshold: (json['autoApproveThreshold'] ?? 50000).toDouble(),
      emailNotifications: json['emailNotifications'] ?? true,
      smsNotifications: json['smsNotifications'] ?? true,
      workingHoursStart: json['workingHoursStart'] ?? '09:00',
      workingHoursEnd: json['workingHoursEnd'] ?? '17:00',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'commissionRate': commissionRate,
      'maxLoanAmount': maxLoanAmount,
      'minLoanAmount': minLoanAmount,
      'allowedTerms': allowedTerms,
      'autoApproveSmallLoans': autoApproveSmallLoans,
      'autoApproveThreshold': autoApproveThreshold,
      'emailNotifications': emailNotifications,
      'smsNotifications': smsNotifications,
      'workingHoursStart': workingHoursStart,
      'workingHoursEnd': workingHoursEnd,
    };
  }
}