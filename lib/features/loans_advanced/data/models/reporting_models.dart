import 'package:flutter/material.dart';

class FinancialReportSummary {
  final double totalDisbursed;
  final double totalRepaid;
  final double totalRevenue;
  final double totalCommission;
  final double outstandingBalance;
  final double defaultRate;
  final int totalLoans;
  final int activeLoans;
  final int overdueLoans;
  final int completedLoans;
  final Map<String, double> monthlyDisbursements;
  final Map<String, double> monthlyRepayments;
  final Map<String, int> loanStatusDistribution;

  FinancialReportSummary({
    required this.totalDisbursed,
    required this.totalRepaid,
    required this.totalRevenue,
    required this.totalCommission,
    required this.outstandingBalance,
    required this.defaultRate,
    required this.totalLoans,
    required this.activeLoans,
    required this.overdueLoans,
    required this.completedLoans,
    required this.monthlyDisbursements,
    required this.monthlyRepayments,
    required this.loanStatusDistribution,
  });

  factory FinancialReportSummary.fromJson(Map<String, dynamic> json) {
    return FinancialReportSummary(
      totalDisbursed: (json['totalDisbursed'] ?? 0).toDouble(),
      totalRepaid: (json['totalRepaid'] ?? 0).toDouble(),
      totalRevenue: (json['totalRevenue'] ?? 0).toDouble(),
      totalCommission: (json['totalCommission'] ?? 0).toDouble(),
      outstandingBalance: (json['outstandingBalance'] ?? 0).toDouble(),
      defaultRate: (json['defaultRate'] ?? 0).toDouble(),
      totalLoans: json['totalLoans'] ?? 0,
      activeLoans: json['activeLoans'] ?? 0,
      overdueLoans: json['overdueLoans'] ?? 0,
      completedLoans: json['completedLoans'] ?? 0,
      monthlyDisbursements: Map<String, double>.from(json['monthlyDisbursements'] ?? {}),
      monthlyRepayments: Map<String, double>.from(json['monthlyRepayments'] ?? {}),
      loanStatusDistribution: Map<String, int>.from(json['loanStatusDistribution'] ?? {}),
    );
  }

  double get repaymentRate => totalDisbursed > 0 ? (totalRepaid / totalDisbursed) * 100 : 0;
  double get portfolioHealth => 100 - defaultRate;
}

class ReportTransaction {
  final String id;
  final DateTime date;
  final String type; // DISBURSEMENT, REPAYMENT, FEE, COMMISSION
  final double amount;
  final String description;
  final String status;
  final String? reference;
  final String? loanId;
  final String? userId;

  ReportTransaction({
    required this.id,
    required this.date,
    required this.type,
    required this.amount,
    required this.description,
    required this.status,
    this.reference,
    this.loanId,
    this.userId,
  });

  factory ReportTransaction.fromJson(Map<String, dynamic> json) {
    return ReportTransaction(
      id: json['id'],
      date: DateTime.parse(json['date']),
      type: json['type'] ?? 'REPAYMENT',
      amount: (json['amount'] ?? 0).toDouble(),
      description: json['description'] ?? '',
      status: json['status'] ?? 'COMPLETED',
      reference: json['reference'],
      loanId: json['loanId'],
      userId: json['userId'],
    );
  }

  String get formattedAmount => 'KSh ${amount.toStringAsFixed(0)}';
  String get formattedDate => '${date.day}/${date.month}/${date.year}';
  
  Color get typeColor {
    switch (type) {
      case 'REPAYMENT':
        return Colors.green;
      case 'DISBURSEMENT':
        return Colors.blue;
      case 'COMMISSION':
        return Colors.orange;
      case 'FEE':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String get typeDisplay {
    switch (type) {
      case 'REPAYMENT':
        return 'Repayment';
      case 'DISBURSEMENT':
        return 'Disbursement';
      case 'COMMISSION':
        return 'Commission';
      case 'FEE':
        return 'Fee';
      default:
        return type;
    }
  }

  IconData get typeIcon {
    switch (type) {
      case 'REPAYMENT':
        return Icons.arrow_circle_down;
      case 'DISBURSEMENT':
        return Icons.arrow_circle_up;
      case 'COMMISSION':
        return Icons.attach_money;
      case 'FEE':
        return Icons.money_off;
      default:
        return Icons.receipt;
    }
  }
}

class ReportFilter {
  final DateTime? startDate;
  final DateTime? endDate;
  final String? type;
  final String? status;
  final String? loanId;
  final String? userId;
  final int page;
  final int limit;

  ReportFilter({
    this.startDate,
    this.endDate,
    this.type,
    this.status,
    this.loanId,
    this.userId,
    this.page = 1,
    this.limit = 20,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'page': page,
      'limit': limit,
    };
    
    if (startDate != null) {
      data['startDate'] = startDate!.toIso8601String();
    }
    if (endDate != null) {
      data['endDate'] = endDate!.toIso8601String();
    }
    if (type != null && type != 'ALL') {
      data['type'] = type;
    }
    if (status != null && status != 'ALL') {
      data['status'] = status;
    }
    if (loanId != null) {
      data['loanId'] = loanId;
    }
    if (userId != null) {
      data['userId'] = userId;
    }
    
    return data;
  }

  ReportFilter copyWith({
    DateTime? startDate,
    DateTime? endDate,
    String? type,
    String? status,
    String? loanId,
    String? userId,
    int? page,
    int? limit,
  }) {
    return ReportFilter(
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      type: type ?? this.type,
      status: status ?? this.status,
      loanId: loanId ?? this.loanId,
      userId: userId ?? this.userId,
      page: page ?? this.page,
      limit: limit ?? this.limit,
    );
  }
}

class ReportResponse {
  final List<ReportTransaction> transactions;
  final int totalTransactions;
  final int currentPage;
  final int totalPages;
  final bool hasNext;
  final bool hasPrev;

  ReportResponse({
    required this.transactions,
    required this.totalTransactions,
    required this.currentPage,
    required this.totalPages,
    required this.hasNext,
    required this.hasPrev,
  });

  factory ReportResponse.fromJson(Map<String, dynamic> json) {
    return ReportResponse(
      transactions: (json['transactions'] as List)
          .map((t) => ReportTransaction.fromJson(t))
          .toList(),
      totalTransactions: json['totalTransactions'] ?? 0,
      currentPage: json['currentPage'] ?? 1,
      totalPages: json['totalPages'] ?? 1,
      hasNext: json['hasNext'] ?? false,
      hasPrev: json['hasPrev'] ?? false,
    );
  }
}

class ReportAnalyticsData {
  final double totalPortfolioValue;
  final double monthlyGrowth;
  final double averageLoanSize;
  final double averageInterestRate;
  final int newCustomersThisMonth;
  final double customerRetentionRate;
  final Map<String, double> revenueByMonth;
  final Map<String, int> loansByStatus;
  final Map<String, double> disbursementTrends;

  ReportAnalyticsData({
    required this.totalPortfolioValue,
    required this.monthlyGrowth,
    required this.averageLoanSize,
    required this.averageInterestRate,
    required this.newCustomersThisMonth,
    required this.customerRetentionRate,
    required this.revenueByMonth,
    required this.loansByStatus,
    required this.disbursementTrends,
  });

  factory ReportAnalyticsData.fromJson(Map<String, dynamic> json) {
    return ReportAnalyticsData(
      totalPortfolioValue: (json['totalPortfolioValue'] ?? 0).toDouble(),
      monthlyGrowth: (json['monthlyGrowth'] ?? 0).toDouble(),
      averageLoanSize: (json['averageLoanSize'] ?? 0).toDouble(),
      averageInterestRate: (json['averageInterestRate'] ?? 0).toDouble(),
      newCustomersThisMonth: json['newCustomersThisMonth'] ?? 0,
      customerRetentionRate: (json['customerRetentionRate'] ?? 0).toDouble(),
      revenueByMonth: Map<String, double>.from(json['revenueByMonth'] ?? {}),
      loansByStatus: Map<String, int>.from(json['loansByStatus'] ?? {}),
      disbursementTrends: Map<String, double>.from(json['disbursementTrends'] ?? {}),
    );
  }
}

class ExportRequest {
  final String format; // CSV, PDF, EXCEL
  final ReportFilter filter;
  final List<String> columns;
  final bool includeCharts;

  ExportRequest({
    required this.format,
    required this.filter,
    required this.columns,
    this.includeCharts = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'format': format,
      'filter': filter.toJson(),
      'columns': columns,
      'includeCharts': includeCharts,
    };
  }
}

class ExportResponse {
  final String downloadUrl;
  final String fileName;
  final String fileSize;
  final DateTime generatedAt;

  ExportResponse({
    required this.downloadUrl,
    required this.fileName,
    required this.fileSize,
    required this.generatedAt,
  });

  factory ExportResponse.fromJson(Map<String, dynamic> json) {
    return ExportResponse(
      downloadUrl: json['downloadUrl'],
      fileName: json['fileName'],
      fileSize: json['fileSize'],
      generatedAt: DateTime.parse(json['generatedAt']),
    );
  }
}