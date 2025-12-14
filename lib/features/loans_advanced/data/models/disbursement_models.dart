import 'package:flutter/material.dart';

class DisbursementRequest {
  final String loanId;
  final String applicationId;
  final double amount;
  final String recipientPhone;
  final String recipientName;
  final String disbursementMethod; 
  final String? bankAccountDetails;
  final String? transactionNotes;

  DisbursementRequest({
    required this.loanId,
    required this.applicationId,
    required this.amount,
    required this.recipientPhone,
    required this.recipientName,
    required this.disbursementMethod,
    this.bankAccountDetails,
    this.transactionNotes,
  });

  Map<String, dynamic> toJson() {
    return {
      'loanId': loanId,
      'applicationId': applicationId,
      'amount': amount,
      'recipientPhone': recipientPhone,
      'recipientName': recipientName,
      'disbursementMethod': disbursementMethod,
      'bankAccountDetails': bankAccountDetails,
      'transactionNotes': transactionNotes,
    };
  }
}

class DisbursementResponse {
  final String id;
  final String loanId;
  final String applicationId;
  final double amount;
  final String status; // PENDING, PROCESSING, COMPLETED, FAILED, CANCELLED
  final String disbursementMethod;
  final String recipientPhone;
  final String recipientName;
  final String? transactionReference;
  final String? mpesaCode;
  final String? failureReason;
  final DateTime initiatedAt;
  final DateTime? completedAt;
  final String initiatedBy;

  DisbursementResponse({
    required this.id,
    required this.loanId,
    required this.applicationId,
    required this.amount,
    required this.status,
    required this.disbursementMethod,
    required this.recipientPhone,
    required this.recipientName,
    this.transactionReference,
    this.mpesaCode,
    this.failureReason,
    required this.initiatedAt,
    this.completedAt,
    required this.initiatedBy,
  });

  factory DisbursementResponse.fromJson(Map<String, dynamic> json) {
    return DisbursementResponse(
      id: json['id'],
      loanId: json['loanId'],
      applicationId: json['applicationId'],
      amount: (json['amount'] ?? 0).toDouble(),
      status: json['status'] ?? 'PENDING',
      disbursementMethod: json['disbursementMethod'] ?? 'M_PESA',
      recipientPhone: json['recipientPhone'],
      recipientName: json['recipientName'],
      transactionReference: json['transactionReference'],
      mpesaCode: json['mpesaCode'],
      failureReason: json['failureReason'],
      initiatedAt: DateTime.parse(json['initiatedAt']),
      completedAt: json['completedAt'] != null ? DateTime.parse(json['completedAt']) : null,
      initiatedBy: json['initiatedBy'],
    );
  }

  String get statusDisplay {
    switch (status) {
      case 'PENDING':
        return 'Pending';
      case 'PROCESSING':
        return 'Processing';
      case 'COMPLETED':
        return 'Completed';
      case 'FAILED':
        return 'Failed';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status;
    }
  }

  Color get statusColor {
    switch (status) {
      case 'PENDING':
        return Colors.orange;
      case 'PROCESSING':
        return Colors.blue;
      case 'COMPLETED':
        return Colors.green;
      case 'FAILED':
        return Colors.red;
      case 'CANCELLED':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  IconData get statusIcon {
    switch (status) {
      case 'PENDING':
        return Icons.pending;
      case 'PROCESSING':
        return Icons.autorenew;
      case 'COMPLETED':
        return Icons.check_circle;
      case 'FAILED':
        return Icons.error;
      case 'CANCELLED':
        return Icons.cancel;
      default:
        return Icons.help_outline;
    }
  }

  String get formattedAmount => 'KSh ${amount.toStringAsFixed(0)}';
  String get formattedInitiatedDate => '${initiatedAt.day}/${initiatedAt.month}/${initiatedAt.year}';
  String get formattedCompletedDate => completedAt != null ? '${completedAt!.day}/${completedAt!.month}/${completedAt!.year}' : 'N/A';
}

class BatchDisbursementRequest {
  final List<String> loanIds;
  final String disbursementMethod;
  final String? transactionNotes;

  BatchDisbursementRequest({
    required this.loanIds,
    required this.disbursementMethod,
    this.transactionNotes,
  });

  Map<String, dynamic> toJson() {
    return {
      'loanIds': loanIds,
      'disbursementMethod': disbursementMethod,
      'transactionNotes': transactionNotes,
    };
  }
}

class BatchDisbursementResponse {
  final String batchId;
  final int totalLoans;
  final int successfulDisbursements;
  final int failedDisbursements;
  final double totalAmount;
  final String status;
  final DateTime initiatedAt;
  final DateTime? completedAt;
  final List<DisbursementResponse> disbursements;

  BatchDisbursementResponse({
    required this.batchId,
    required this.totalLoans,
    required this.successfulDisbursements,
    required this.failedDisbursements,
    required this.totalAmount,
    required this.status,
    required this.initiatedAt,
    this.completedAt,
    required this.disbursements,
  });

  factory BatchDisbursementResponse.fromJson(Map<String, dynamic> json) {
    return BatchDisbursementResponse(
      batchId: json['batchId'],
      totalLoans: json['totalLoans'] ?? 0,
      successfulDisbursements: json['successfulDisbursements'] ?? 0,
      failedDisbursements: json['failedDisbursements'] ?? 0,
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      status: json['status'] ?? 'PROCESSING',
      initiatedAt: DateTime.parse(json['initiatedAt']),
      completedAt: json['completedAt'] != null ? DateTime.parse(json['completedAt']) : null,
      disbursements: (json['disbursements'] as List)
          .map((d) => DisbursementResponse.fromJson(d))
          .toList(),
    );
  }

  double get successRate => totalLoans > 0 ? (successfulDisbursements / totalLoans) * 100 : 0;
  String get formattedTotalAmount => 'KSh ${totalAmount.toStringAsFixed(0)}';
}

class DisbursementStats {
  final int totalDisbursements;
  final int pendingDisbursements;
  final int completedDisbursements;
  final int failedDisbursements;
  final double totalAmountDisbursed;
  final double monthlyAmountDisbursed;
  final double averageDisbursementAmount;
  final Map<String, int> disbursementsByMethod;

  DisbursementStats({
    required this.totalDisbursements,
    required this.pendingDisbursements,
    required this.completedDisbursements,
    required this.failedDisbursements,
    required this.totalAmountDisbursed,
    required this.monthlyAmountDisbursed,
    required this.averageDisbursementAmount,
    required this.disbursementsByMethod,
  });

  factory DisbursementStats.fromJson(Map<String, dynamic> json) {
    return DisbursementStats(
      totalDisbursements: json['totalDisbursements'] ?? 0,
      pendingDisbursements: json['pendingDisbursements'] ?? 0,
      completedDisbursements: json['completedDisbursements'] ?? 0,
      failedDisbursements: json['failedDisbursements'] ?? 0,
      totalAmountDisbursed: (json['totalAmountDisbursed'] ?? 0).toDouble(),
      monthlyAmountDisbursed: (json['monthlyAmountDisbursed'] ?? 0).toDouble(),
      averageDisbursementAmount: (json['averageDisbursementAmount'] ?? 0).toDouble(),
      disbursementsByMethod: Map<String, int>.from(json['disbursementsByMethod'] ?? {}),
    );
  }

  double get successRate => totalDisbursements > 0 
      ? (completedDisbursements / totalDisbursements) * 100 
      : 0;
}