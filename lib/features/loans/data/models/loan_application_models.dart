import 'package:flutter/material.dart';

class LoanApplication {
  final String id;
  final double amount;
  final String purpose;
  final int term;
  final String status;
  final double? proposedAmount;
  final String? rejectionReason; 
  final String userId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? applicantName; 
  final String? applicantEmail;

  LoanApplication({
    required this.id,
    required this.amount,
    required this.purpose,
    required this.term,
    required this.status,
    this.proposedAmount,
    this.rejectionReason, 
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
    this.applicantName, 
    this.applicantEmail,
  });
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'purpose': purpose,
      'term': term,
      'status': status,
      'userId': userId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'proposedAmount': proposedAmount,
      'rejectionReason': rejectionReason, 
      'applicantName': applicantName,
      'applicantEmail': applicantEmail,
    };
  }

  factory LoanApplication.fromJson(Map<String, dynamic> json) {
    return LoanApplication(
      id: json['id'],
      amount: (json['amount'] ?? 0).toDouble(),
      purpose: json['purpose'] ?? '',
      term: json['term'] ?? 0,
      status: json['status'] ?? 'PENDING',
      proposedAmount: json['proposedAmount'] != null ? (json['proposedAmount'] as num).toDouble() : null,
      rejectionReason: json['rejectionReason'] as String?, 
      userId: json['userId'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
      applicantName: json['applicantName'], 
      applicantEmail: json['applicantEmail'], 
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
      case 'AMENDED':
        return 'Amended';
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
      case 'AMENDED':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  String get formattedAmount => 'KSh ${amount.toStringAsFixed(0)}';
  String get formattedTerm => '$term months';
  String get formattedDate => '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  
  String get detailedStatus {
    switch (status) {
      case 'PENDING':
        return 'Your loan is under review';
      case 'APPROVED':
        return 'Your loan has been approved';
      case 'REJECTED':
        return 'Your loan has been rejected';
      case 'AMENDED':
        return 'Your loan has been amended. Please review the changes';
      default:
        return 'Status: $status';
    }
  }
  
  IconData get statusIcon {
    switch (status) {
      case 'PENDING':
        return Icons.pending_actions;
      case 'APPROVED':
        return Icons.check_circle;
      case 'REJECTED':
        return Icons.cancel;
      case 'AMENDED':
        return Icons.edit_note;
      default:
        return Icons.help_outline;
    }
  }
}

class LoanApplicationRequest {
  final double amount;
  final String purpose;
  final int term;

  LoanApplicationRequest({
    required this.amount,
    required this.purpose,
    required this.term,
  });

  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'purpose': purpose,
      'term': term,
    };
  }
}

class LoanApplicationResponse {
  final String id;
  final double amount;
  final String purpose;
  final int term;
  final String status;
  final double? proposedAmount;
  final String? rejectionReason; 
  final String userId;
  final DateTime createdAt;
  final DateTime updatedAt;

  LoanApplicationResponse({
    required this.id,
    required this.amount,
    required this.purpose,
    required this.term,
    required this.status,
    this.proposedAmount,
    this.rejectionReason, 
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory LoanApplicationResponse.fromJson(Map<String, dynamic> json) {
    return LoanApplicationResponse(
      id: json['id'],
      amount: (json['amount'] ?? 0).toDouble(),
      purpose: json['purpose'] ?? '',
      term: json['term'] ?? 0,
      status: json['status'] ?? 'PENDING',
      proposedAmount: json['proposedAmount'] != null ? (json['proposedAmount'] as num).toDouble() : null,
      rejectionReason: json['rejectionReason'] as String?, 
      userId: json['userId'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}