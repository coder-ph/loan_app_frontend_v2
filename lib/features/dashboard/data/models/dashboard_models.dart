import 'package:flutter/material.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';

class DashboardStats {
  final int totalApplications;
  final int totalLoans;
  final int activeLoans;
  final double totalBorrowed;
  final double totalPaid;
  final double remainingBalance;

  DashboardStats({
    required this.totalApplications,
    required this.totalLoans,
    required this.activeLoans,
    required this.totalBorrowed,
    required this.totalPaid,
    required this.remainingBalance,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      totalApplications: json['totalApplications'] ?? 0,
      totalLoans: json['totalLoans'] ?? 0,
      activeLoans: json['activeLoans'] ?? 0,
      totalBorrowed: (json['totalBorrowed'] ?? 0).toDouble(),
      totalPaid: (json['totalPaid'] ?? 0).toDouble(),
      remainingBalance: (json['remainingBalance'] ?? 0).toDouble(),
    );
  }
}