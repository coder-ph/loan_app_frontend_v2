import 'package:flutter/material.dart';

class EarlyRepaymentCalculation {
  final String id;
  final String loanId;
  final double currentBalance;
  final double earlyRepaymentAmount;
  final double interestSavings;
  final double totalSavings;
  final DateTime newCompletionDate;
  final int monthsSaved;
  final double newMonthlyPayment;
  final int remainingMonths;
  final DateTime calculationDate;

  EarlyRepaymentCalculation({
    required this.id,
    required this.loanId,
    required this.currentBalance,
    required this.earlyRepaymentAmount,
    required this.interestSavings,
    required this.totalSavings,
    required this.newCompletionDate,
    required this.monthsSaved,
    required this.newMonthlyPayment,
    required this.remainingMonths,
    required this.calculationDate,
  });

  factory EarlyRepaymentCalculation.fromJson(Map<String, dynamic> json) {
    return EarlyRepaymentCalculation(
      id: json['id'] ?? '',
      loanId: json['loanId'] ?? '',
      currentBalance: (json['currentBalance'] ?? 0).toDouble(),
      earlyRepaymentAmount: (json['earlyRepaymentAmount'] ?? 0).toDouble(),
      interestSavings: (json['interestSavings'] ?? 0).toDouble(),
      totalSavings: (json['totalSavings'] ?? 0).toDouble(),
      newCompletionDate: DateTime.parse(json['newCompletionDate']),
      monthsSaved: json['monthsSaved'] ?? 0,
      newMonthlyPayment: (json['newMonthlyPayment'] ?? 0).toDouble(),
      remainingMonths: json['remainingMonths'] ?? 0,
      calculationDate: DateTime.parse(json['calculationDate']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'loanId': loanId,
      'currentBalance': currentBalance,
      'earlyRepaymentAmount': earlyRepaymentAmount,
      'interestSavings': interestSavings,
      'totalSavings': totalSavings,
      'newCompletionDate': newCompletionDate.toIso8601String(),
      'monthsSaved': monthsSaved,
      'newMonthlyPayment': newMonthlyPayment,
      'remainingMonths': remainingMonths,
    };
  }

  String get formattedCurrentBalance => 'KSh ${currentBalance.toStringAsFixed(0)}';
  String get formattedRepaymentAmount => 'KSh ${earlyRepaymentAmount.toStringAsFixed(0)}';
  String get formattedInterestSavings => 'KSh ${interestSavings.toStringAsFixed(0)}';
  String get formattedTotalSavings => 'KSh ${totalSavings.toStringAsFixed(0)}';
  String get formattedNewMonthlyPayment => 'KSh ${newMonthlyPayment.toStringAsFixed(0)}';
  String get formattedNewDate => '${newCompletionDate.day}/${newCompletionDate.month}/${newCompletionDate.year}';
}

class RestructuringRequest {
  final String id;
  final String loanId;
  final String reason;
  final double? requestedAmount;
  final int? requestedTerm;
  final String status;
  final DateTime createdAt;
  final String? notes;
  final DateTime? processedAt;

  RestructuringRequest({
    required this.id,
    required this.loanId,
    required this.reason,
    this.requestedAmount,
    this.requestedTerm,
    required this.status,
    required this.createdAt,
    this.notes,
    this.processedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'loanId': loanId,
      'reason': reason,
      'requestedAmount': requestedAmount,
      'requestedTerm': requestedTerm,
      'status': status,
    };
  }

  factory RestructuringRequest.fromJson(Map<String, dynamic> json) {
    return RestructuringRequest(
      id: json['id'] ?? '',
      loanId: json['loanId'] ?? '',
      reason: json['reason'] ?? '',
      requestedAmount: json['requestedAmount'] != null ? (json['requestedAmount'] as num).toDouble() : null,
      requestedTerm: json['requestedTerm'],
      status: json['status'] ?? 'PENDING',
      createdAt: DateTime.parse(json['createdAt']),
      notes: json['notes'],
      processedAt: json['processedAt'] != null ? DateTime.parse(json['processedAt']) : null,
    );
  }

  String get statusDisplay {
    switch (status) {
      case 'PENDING':
        return 'Pending Review';
      case 'APPROVED':
        return 'Approved';
      case 'REJECTED':
        return 'Rejected';
      case 'PROCESSING':
        return 'Processing';
      default:
        return status;
    }
  }

  Color get statusColor {
    switch (status) {
      case 'PENDING':
        return Colors.orange;
      case 'APPROVED':
        return Colors.green;
      case 'REJECTED':
        return Colors.red;
      case 'PROCESSING':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  String get formattedRequestedAmount => requestedAmount != null ? 'KSh ${requestedAmount!.toStringAsFixed(0)}' : 'Not specified';
  String get formattedRequestedTerm => requestedTerm != null ? '$requestedTerm months' : 'Not specified';
  String get formattedCreatedAt => '${createdAt.day}/${createdAt.month}/${createdAt.year}';
}

class PaymentReminder {
  final String id;
  final String loanId;
  final bool enabled;
  final int daysBefore;
  final List<String> methods; // 'push', 'sms', 'email'
  final DateTime createdAt;
  final DateTime updatedAt;

  PaymentReminder({
    required this.id,
    required this.loanId,
    required this.enabled,
    required this.daysBefore,
    required this.methods,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PaymentReminder.fromJson(Map<String, dynamic> json) {
    return PaymentReminder(
      id: json['id'] ?? '',
      loanId: json['loanId'] ?? '',
      enabled: json['enabled'] ?? false,
      daysBefore: json['daysBefore'] ?? 3,
      methods: List<String>.from(json['methods'] ?? ['push']),
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'loanId': loanId,
      'enabled': enabled,
      'daysBefore': daysBefore,
      'methods': methods,
    };
  }

  String get methodsDisplay {
    return methods.map((method) {
      switch (method) {
        case 'push':
          return 'Push Notification';
        case 'sms':
          return 'SMS';
        case 'email':
          return 'Email';
        default:
          return method;
      }
    }).join(', ');
  }
}

class BulkPaymentRequest {
  final List<String> loanIds;
  final double totalAmount;
  final String phoneNumber;

  BulkPaymentRequest({
    required this.loanIds,
    required this.totalAmount,
    required this.phoneNumber,
  });

  Map<String, dynamic> toJson() {
    return {
      'loanIds': loanIds,
      'totalAmount': totalAmount,
      'phoneNumber': phoneNumber,
    };
  }
}

class BulkPaymentResponse {
  final String transactionId;
  final String checkoutRequestId;
  final String customerMessage;
  final double totalAmount;
  final int loansCount;

  BulkPaymentResponse({
    required this.transactionId,
    required this.checkoutRequestId,
    required this.customerMessage,
    required this.totalAmount,
    required this.loansCount,
  });

  factory BulkPaymentResponse.fromJson(Map<String, dynamic> json) {
    return BulkPaymentResponse(
      transactionId: json['transactionId'] ?? '',
      checkoutRequestId: json['checkoutRequestId'] ?? '',
      customerMessage: json['customerMessage'] ?? '',
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      loansCount: json['loansCount'] ?? 0,
    );
  }

  String get formattedTotalAmount => 'KSh ${totalAmount.toStringAsFixed(0)}';
}

class EarlyRepaymentEligibility {
  final bool eligible;
  final String reason;
  final double minimumAmount;
  final double maximumAmount;
  final double? processingFee;
  final List<String> restrictions;

  EarlyRepaymentEligibility({
    required this.eligible,
    required this.reason,
    required this.minimumAmount,
    required this.maximumAmount,
    this.processingFee,
    this.restrictions = const [],
  });

  factory EarlyRepaymentEligibility.fromJson(Map<String, dynamic> json) {
    return EarlyRepaymentEligibility(
      eligible: json['eligible'] ?? false,
      reason: json['reason'] ?? '',
      minimumAmount: (json['minimumAmount'] ?? 0).toDouble(),
      maximumAmount: (json['maximumAmount'] ?? 0).toDouble(),
      processingFee: json['processingFee'] != null ? (json['processingFee'] as num).toDouble() : null,
      restrictions: List<String>.from(json['restrictions'] ?? []),
    );
  }

  String get formattedMinimumAmount => 'KSh ${minimumAmount.toStringAsFixed(0)}';
  String get formattedMaximumAmount => 'KSh ${maximumAmount.toStringAsFixed(0)}';
  String get formattedProcessingFee => processingFee != null ? 'KSh ${processingFee!.toStringAsFixed(0)}' : 'None';
}