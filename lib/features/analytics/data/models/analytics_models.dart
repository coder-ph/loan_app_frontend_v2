import 'package:flutter/material.dart';

class FinancialSummary {
  final double totalBorrowed;
  final double totalRepaid;
  final double totalInterestPaid;
  final double totalPenaltiesPaid;
  final double outstandingBalance;
  final int totalLoans;
  final int activeLoans;
  final int completedLoans;

  FinancialSummary({
    required this.totalBorrowed,
    required this.totalRepaid,
    required this.totalInterestPaid,
    required this.totalPenaltiesPaid,
    required this.outstandingBalance,
    required this.totalLoans,
    required this.activeLoans,
    required this.completedLoans,
  });

  factory FinancialSummary.fromJson(Map<String, dynamic> json) {
    return FinancialSummary(
      totalBorrowed: (json['totalBorrowed'] ?? 0).toDouble(),
      totalRepaid: (json['totalRepaid'] ?? 0).toDouble(),
      totalInterestPaid: (json['totalInterestPaid'] ?? 0).toDouble(),
      totalPenaltiesPaid: (json['totalPenaltiesPaid'] ?? 0).toDouble(),
      outstandingBalance: (json['outstandingBalance'] ?? 0).toDouble(),
      totalLoans: json['totalLoans'] ?? 0,
      activeLoans: json['activeLoans'] ?? 0,
      completedLoans: json['completedLoans'] ?? 0,
    );
  }

  double get repaymentProgress => totalBorrowed > 0 ? totalRepaid / totalBorrowed : 0;
  double get savingsFromOnTimePayments => totalPenaltiesPaid * 0.8;
}

class MonthlyData {
  final String month;
  final double amount;
  final String type; 

  MonthlyData({
    required this.month,
    required this.amount,
    required this.type,
  });

  factory MonthlyData.fromJson(Map<String, dynamic> json) {
    return MonthlyData(
      month: json['month'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      type: json['type'] ?? '',
    );
  }
}

class PaymentSchedule {
  final DateTime dueDate;
  final double amountDue;
  final double principal;
  final double interest;
  final double penalties;
  final String status; 

  PaymentSchedule({
    required this.dueDate,
    required this.amountDue,
    required this.principal,
    required this.interest,
    required this.penalties,
    required this.status,
  });

  factory PaymentSchedule.fromJson(Map<String, dynamic> json) {
    return PaymentSchedule(
      dueDate: DateTime.parse(json['dueDate']),
      amountDue: (json['amountDue'] ?? 0).toDouble(),
      principal: (json['principal'] ?? 0).toDouble(),
      interest: (json['interest'] ?? 0).toDouble(),
      penalties: (json['penalties'] ?? 0).toDouble(),
      status: json['status'] ?? 'upcoming',
    );
  }

  String get formattedDate => '${dueDate.day}/${dueDate.month}/${dueDate.year}';
  String get formattedAmount => 'KSh ${amountDue.toStringAsFixed(0)}';

  Color get statusColor {
    switch (status) {
      case 'paid':
        return Colors.green;
      case 'upcoming':
        return Colors.blue;
      case 'due':
        return Colors.orange;
      case 'overdue':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String get statusDisplay {
    switch (status) {
      case 'paid':
        return 'Paid';
      case 'upcoming':
        return 'Upcoming';
      case 'due':
        return 'Due';
      case 'overdue':
        return 'Overdue';
      default:
        return status;
    }
  }
}

class FinancialInsight {
  final String title;
  final String description;
  final String type; 
  final String icon;

  FinancialInsight({
    required this.title,
    required this.description,
    required this.type,
    required this.icon,
  });

  factory FinancialInsight.fromJson(Map<String, dynamic> json) {
    return FinancialInsight(
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      type: json['type'] ?? 'info',
      icon: json['icon'] ?? 'info',
    );
  }

  Color get typeColor {
    switch (type) {
      case 'positive':
        return Colors.green;
      case 'warning':
        return Colors.orange;
      case 'info':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  IconData get typeIcon {
    switch (icon) {
      case 'trending_up':
        return Icons.trending_up;
      case 'warning':
        return Icons.warning;
      case 'savings':
        return Icons.savings;
      case 'schedule':
        return Icons.schedule;
      case 'payments':
        return Icons.payments;
      default:
        return Icons.info;
    }
  }
}