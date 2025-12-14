import 'package:flutter/material.dart';

class PaginationInfo {
  final int currentPage;
  final int totalPages;
  final bool hasNext;
  final bool hasPrev;

  PaginationInfo({
    required this.currentPage,
    required this.totalPages,
    required this.hasNext,
    required this.hasPrev,
  });

  factory PaginationInfo.fromJson(Map<String, dynamic> json) {
    return PaginationInfo(
      currentPage: json['currentPage'] ?? 1,
      totalPages: json['totalPages'] ?? 1,
      hasNext: json['hasNext'] ?? false,
      hasPrev: json['hasPrev'] ?? false,
    );
  }
}

class RepaymentRequest {
  final double amount;
  final String phoneNumber;

  RepaymentRequest({
    required this.amount,
    required this.phoneNumber,
  });

  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'phoneNumber': phoneNumber,
    };
  }
}

class RepaymentResponse {
  final String transactionId;
  final String checkoutRequestId;
  final String customerMessage;
  final double totalDue;
  final double amountPaid;
  final double penalties;

  RepaymentResponse({
    required this.transactionId,
    required this.checkoutRequestId,
    required this.customerMessage,
    required this.totalDue,
    required this.amountPaid,
    required this.penalties,
  });

  factory RepaymentResponse.fromJson(Map<String, dynamic> json) {
    return RepaymentResponse(
      transactionId: json['transactionId'],
      checkoutRequestId: json['checkoutRequestId'],
      customerMessage: json['customerMessage'],
      totalDue: (json['totalDue'] ?? 0).toDouble(),
      amountPaid: (json['amountPaid'] ?? 0).toDouble(),
      penalties: (json['penalties'] ?? 0).toDouble(),
    );
  }
}

class Transaction {
  final String id;
  final double amount;
  final String type;
  final String status;
  final String? mpesaCode;
  final String description;
  final String userId;
  final String? loanId;
  final DateTime createdAt;
  final DateTime updatedAt;

  Transaction({
    required this.id,
    required this.amount,
    required this.type,
    required this.status,
    this.mpesaCode,
    required this.description,
    required this.userId,
    this.loanId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'],
      amount: (json['amount'] ?? 0).toDouble(),
      type: json['type'] ?? '',
      status: json['status'] ?? '',
      mpesaCode: json['mpesaCode'],
      description: json['description'] ?? '',
      userId: json['userId'],
      loanId: json['loanId'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }

  String get statusDisplay {
    switch (status) {
      case 'PENDING':
        return 'Pending';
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

  String get typeDisplay {
    switch (type) {
      case 'DISBURSEMENT':
        return 'Loan Disbursement';
      case 'REPAYMENT':
        return 'Loan Repayment';
      case 'FEE':
        return 'Service Fee';
      default:
        return type;
    }
  }

  String get formattedAmount => 'KSh ${amount.toStringAsFixed(0)}';
  String get formattedDate => '${createdAt.day}/${createdAt.month}/${createdAt.year}';
}

class TransactionListResponse {
  final List<Transaction> transactions;
  final PaginationInfo pagination;

  TransactionListResponse({
    required this.transactions,
    required this.pagination,
  });

  factory TransactionListResponse.fromJson(Map<String, dynamic> json) {
    final transactions = (json['transactions'] as List)
        .map((transaction) => Transaction.fromJson(transaction))
        .toList();
    
    final pagination = PaginationInfo.fromJson(json['pagination']);
    
    return TransactionListResponse(
      transactions: transactions,
      pagination: pagination,
    );
  }
}