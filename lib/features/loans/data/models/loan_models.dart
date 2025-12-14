import 'package:flutter/material.dart';

class Loan {
  final String id;
  final double principalAmount;
  final double interestRate;
  final double totalAmount;
  final double amountPaid;
  final double penaltyAmount;
  final double penaltyRate;
  final DateTime dueDate;
  final String status;
  final String userId;
  final String? applicationId; // Make nullable
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastPenaltyCalculation; // Add this field

  Loan({
    required this.id,
    required this.principalAmount,
    required this.interestRate,
    required this.totalAmount,
    required this.amountPaid,
    required this.penaltyAmount,
    required this.penaltyRate,
    required this.dueDate,
    required this.status,
    required this.userId,
    this.applicationId, // Make nullable
    required this.createdAt,
    required this.updatedAt,
    this.lastPenaltyCalculation, // Add this field
  });

  factory Loan.fromJson(Map<String, dynamic> json) {
    print('🔍 Parsing loan JSON: $json');
    
    try {
      return Loan(
        id: json['id']?.toString() ?? '',
        principalAmount: (json['principalAmount'] ?? 0).toDouble(),
        interestRate: (json['interestRate'] ?? 0).toDouble(),
        totalAmount: (json['totalAmount'] ?? 0).toDouble(),
        amountPaid: (json['amountPaid'] ?? 0).toDouble(),
        penaltyAmount: (json['penaltyAmount'] ?? 0).toDouble(),
        penaltyRate: (json['penaltyRate'] ?? 0).toDouble(),
        dueDate: DateTime.parse(json['dueDate']?.toString() ?? DateTime.now().toIso8601String()),
        status: json['status']?.toString() ?? 'ACTIVE',
        userId: json['userId']?.toString() ?? '',
        applicationId: json['applicationId']?.toString(), // Make nullable
        createdAt: DateTime.parse(json['createdAt']?.toString() ?? DateTime.now().toIso8601String()),
        updatedAt: DateTime.parse(json['updatedAt']?.toString() ?? DateTime.now().toIso8601String()),
        lastPenaltyCalculation: json['lastPenaltyCalculation'] != null 
            ? DateTime.parse(json['lastPenaltyCalculation']?.toString() ?? '')
            : null,
      );
    } catch (e) {
      print('❌ Error parsing loan: $e');
      print('❌ Problematic JSON: $json');
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'principalAmount': principalAmount,
      'interestRate': interestRate,
      'totalAmount': totalAmount,
      'amountPaid': amountPaid,
      'penaltyAmount': penaltyAmount,
      'penaltyRate': penaltyRate,
      'dueDate': dueDate.toIso8601String(),
      'status': status,
      'userId': userId,
      'applicationId': applicationId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'lastPenaltyCalculation': lastPenaltyCalculation?.toIso8601String(),
    };
  }

  String get statusDisplay {
    switch (status) {
      case 'ACTIVE':
        return 'Active';
      case 'PAID':
        return 'Paid';
      case 'DEFAULTED':
        return 'Defaulted';
      case 'OVERDUE':
        return 'Overdue';
      default:
        return status;
    }
  }

  Color get statusColor {
    switch (status) {
      case 'ACTIVE':
        return Colors.green;
      case 'PAID':
        return Colors.blue;
      case 'DEFAULTED':
        return Colors.red;
      case 'OVERDUE':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  double get remainingBalance => totalAmount - amountPaid;
  double get progress => totalAmount > 0 ? amountPaid / totalAmount : 0;
  bool get isOverdue => status == 'OVERDUE';
  bool get isActive => status == 'ACTIVE' || status == 'OVERDUE';

  String get formattedPrincipal => 'KSh ${principalAmount.toStringAsFixed(0)}';
  String get formattedTotal => 'KSh ${totalAmount.toStringAsFixed(0)}';
  String get formattedPaid => 'KSh ${amountPaid.toStringAsFixed(0)}';
  String get formattedRemaining => 'KSh ${remainingBalance.toStringAsFixed(0)}';
  String get formattedDueDate => '${dueDate.day}/${dueDate.month}/${dueDate.year}';
  
  int get daysUntilDue => dueDate.difference(DateTime.now()).inDays;
  String get dueStatus {
    if (status == 'PAID') return 'Fully Paid';
    if (status == 'DEFAULTED') return 'Defaulted';
    if (isOverdue) return '${-daysUntilDue} days overdue';
    if (daysUntilDue < 0) return 'Overdue';
    if (daysUntilDue == 0) return 'Due today';
    if (daysUntilDue == 1) return 'Due tomorrow';
    return 'Due in $daysUntilDue days';
  }

  Color get dueStatusColor {
    if (status == 'PAID') return Colors.green;
    if (status == 'DEFAULTED') return Colors.red;
    if (isOverdue || daysUntilDue < 0) return Colors.red;
    if (daysUntilDue <= 7) return Colors.orange;
    return Colors.green;
  }
}

class LoanMetrics {
  final double totalRepaid;
  final double totalFeesPaid;
  final double principalRepaid;
  final double interestRepaid;
  final double remainingPrincipal;
  final double remainingInterest;
  final double outstandingFees;
  final double remainingBalance;
  final double progress;
  final bool isOverdue;
  final int daysOverdue;

  LoanMetrics({
    required this.totalRepaid,
    required this.totalFeesPaid,
    required this.principalRepaid,
    required this.interestRepaid,
    required this.remainingPrincipal,
    required this.remainingInterest,
    required this.outstandingFees,
    required this.remainingBalance,
    required this.progress,
    required this.isOverdue,
    required this.daysOverdue,
  });

  factory LoanMetrics.fromJson(Map<String, dynamic> json) {
    print('🔍 Parsing loan metrics JSON: $json');
    
    try {
      return LoanMetrics(
        totalRepaid: (json['totalRepaid'] ?? 0).toDouble(),
        totalFeesPaid: (json['totalFeesPaid'] ?? 0).toDouble(),
        principalRepaid: (json['principalRepaid'] ?? 0).toDouble(),
        interestRepaid: (json['interestRepaid'] ?? 0).toDouble(),
        remainingPrincipal: (json['remainingPrincipal'] ?? 0).toDouble(),
        remainingInterest: (json['remainingInterest'] ?? 0).toDouble(),
        outstandingFees: (json['outstandingFees'] ?? 0).toDouble(),
        remainingBalance: (json['remainingBalance'] ?? 0).toDouble(),
        progress: (json['progress'] ?? 0).toDouble(),
        isOverdue: json['isOverdue'] ?? false,
        daysOverdue: json['daysOverdue'] ?? 0,
      );
    } catch (e) {
      print('❌ Error parsing loan metrics: $e');
      print('❌ Problematic JSON: $json');
      rethrow;
    }
  }
}

class PaymentBreakdown {
  final double principal;
  final double interest;
  final double penalties;
  final double totalOwed;
  final String interestRate;
  final String penaltyRate;

  PaymentBreakdown({
    required this.principal,
    required this.interest,
    required this.penalties,
    required this.totalOwed,
    required this.interestRate,
    required this.penaltyRate,
  });

  factory PaymentBreakdown.fromJson(Map<String, dynamic> json) {
    print('🔍 Parsing payment breakdown JSON: $json');
    
    try {
      return PaymentBreakdown(
        principal: (json['principal'] ?? 0).toDouble(),
        interest: (json['interest'] ?? 0).toDouble(),
        penalties: (json['penalties'] ?? 0).toDouble(),
        totalOwed: (json['totalOwed'] ?? 0).toDouble(),
        interestRate: json['interestRate']?.toString() ?? '0%',
        penaltyRate: json['penaltyRate']?.toString() ?? '0%',
      );
    } catch (e) {
      print('❌ Error parsing payment breakdown: $e');
      print('❌ Problematic JSON: $json');
      rethrow;
    }
  }
}

class ActiveLoansResponse {
  final List<Loan> activeLoans;
  final int totalActiveLoans;
  final double totalOutstanding;
  final double totalMonthlyPayment;

  ActiveLoansResponse({
    required this.activeLoans,
    required this.totalActiveLoans,
    required this.totalOutstanding,
    required this.totalMonthlyPayment,
  });

  factory ActiveLoansResponse.fromJson(Map<String, dynamic> json) {
    print('🔍 Parsing active loans response JSON: $json');
    
    try {
      List<Loan> loans = [];
      
      if (json['activeLoans'] is List) {
        loans = (json['activeLoans'] as List)
            .map((loanJson) {
              try {
                return Loan.fromJson(loanJson);
              } catch (e) {
                print('❌ Error parsing individual loan: $e');
                print('❌ Problematic loan JSON: $loanJson');
                // Return a default loan instead of failing completely
                return Loan(
                  id: 'error-${DateTime.now().millisecondsSinceEpoch}',
                  principalAmount: 0,
                  interestRate: 0,
                  totalAmount: 0,
                  amountPaid: 0,
                  penaltyAmount: 0,
                  penaltyRate: 0,
                  dueDate: DateTime.now(),
                  status: 'ACTIVE',
                  userId: 'unknown',
                  createdAt: DateTime.now(),
                  updatedAt: DateTime.now(),
                );
              }
            })
            .toList();
      }
      
      return ActiveLoansResponse(
        activeLoans: loans,
        totalActiveLoans: (json['totalActiveLoans'] ?? 0).toInt(),
        totalOutstanding: (json['totalOutstanding'] ?? 0).toDouble(),
        totalMonthlyPayment: (json['totalMonthlyPayment'] ?? 0).toDouble(),
      );
    } catch (e) {
      print('❌ Error parsing active loans response: $e');
      print('❌ Problematic JSON: $json');
      
      // Return empty response instead of throwing
      return ActiveLoansResponse(
        activeLoans: [],
        totalActiveLoans: 0,
        totalOutstanding: 0,
        totalMonthlyPayment: 0,
      );
    }
  }
}