import 'package:flutter/material.dart';
import 'package:loan_app/shared/models/user_model.dart';

class AdminStats {
  final int totalUsers;
  final int totalLoans;
  final int activeLoans;
  final int pendingApplications;
  final int overdueLoans;
  final double totalLoanAmount;
  final double totalRepaidAmount;
  final double repaymentRate;
  final String timestamp;

  AdminStats({
    required this.totalUsers,
    required this.totalLoans,
    required this.activeLoans,
    required this.pendingApplications,
    required this.overdueLoans,
    required this.totalLoanAmount,
    required this.totalRepaidAmount,
    required this.repaymentRate,
    required this.timestamp,
  });

  factory AdminStats.fromJson(Map<String, dynamic> json) {
    return AdminStats(
      totalUsers: _safeParseInt(json['totalUsers']),
      totalLoans: _safeParseInt(json['totalLoans']),
      activeLoans: _safeParseInt(json['activeLoans']),
      pendingApplications: _safeParseInt(json['pendingApplications']),
      overdueLoans: _safeParseInt(json['overdueLoans']),
      totalLoanAmount: _safeParseDouble(json['totalLoanAmount']),
      totalRepaidAmount: _safeParseDouble(json['totalRepaidAmount']),
      repaymentRate: _safeParseDouble(json['repaymentRate']),
      timestamp: json['timestamp'] ?? '',
    );
  }

  static int _safeParseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static double _safeParseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  // REMOVE the duplicate repaymentRate getter and replace with:
  double get calculatedRepaymentRate => totalLoanAmount > 0 ? (totalRepaidAmount / totalLoanAmount) * 100 : 0;
  double get averageLoanAmount => totalLoans > 0 ? totalLoanAmount / totalLoans : 0;
}

class SystemHealth {
  final String status;
  final DateTime lastChecked;
  final int activeConnections;
  final double memoryUsage;
  final double cpuUsage;
  final String databaseStatus;
  final String apiStatus;
  final ConnectionDetails? connectionDetails; // Add this

  SystemHealth({
    required this.status,
    required this.lastChecked,
    required this.activeConnections,
    required this.memoryUsage,
    required this.cpuUsage,
    required this.databaseStatus,
    required this.apiStatus,
    this.connectionDetails,
  });

  factory SystemHealth.fromJson(Map<String, dynamic> json) {
    print('🔧 Parsing SystemHealth from JSON: $json');
    
    // Handle the actual backend response structure
    final serverStatus = json['status'] ?? 'UNKNOWN';
    final databaseStatus = json['databaseStatus'] ?? 'Unknown';
    final apiStatus = json['apiStatus'] ?? 'Unknown';
    
    // Parse memory usage - ensure it's a number
    double memoryUsagePercent = 0.0;
    if (json['memoryUsage'] != null) {
      if (json['memoryUsage'] is double) {
        memoryUsagePercent = json['memoryUsage'];
      } else if (json['memoryUsage'] is int) {
        memoryUsagePercent = (json['memoryUsage'] as int).toDouble();
      } else if (json['memoryUsage'] is String) {
        memoryUsagePercent = double.tryParse(json['memoryUsage']) ?? 0.0;
      }
    }
    
    // Parse CPU usage - ensure it's a number
    double cpuUsagePercent = 0.0;
    if (json['cpuUsage'] != null) {
      if (json['cpuUsage'] is double) {
        cpuUsagePercent = json['cpuUsage'];
      } else if (json['cpuUsage'] is int) {
        cpuUsagePercent = (json['cpuUsage'] as int).toDouble();
      } else if (json['cpuUsage'] is String) {
        cpuUsagePercent = double.tryParse(json['cpuUsage']) ?? 0.0;
      }
    }
    
    // Parse active connections
    int activeConnectionsCount = 0;
    if (json['activeConnections'] != null) {
      if (json['activeConnections'] is int) {
        activeConnectionsCount = json['activeConnections'];
      } else if (json['activeConnections'] is String) {
        activeConnectionsCount = int.tryParse(json['activeConnections']) ?? 0;
      }
    }
    
    // Parse connection details
    ConnectionDetails? connectionDetails;
    if (json['connectionDetails'] != null) {
      connectionDetails = ConnectionDetails.fromJson(json['connectionDetails']);
    }
    
    // Parse timestamp
    DateTime lastChecked;
    try {
      lastChecked = DateTime.parse(json['lastChecked'] ?? DateTime.now().toIso8601String());
    } catch (e) {
      print('❌ Error parsing lastChecked: $e');
      lastChecked = DateTime.now();
    }

    return SystemHealth(
      status: serverStatus.toString().toUpperCase(),
      lastChecked: lastChecked,
      activeConnections: activeConnectionsCount,
      memoryUsage: memoryUsagePercent,
      cpuUsage: cpuUsagePercent,
      databaseStatus: databaseStatus.toString(),
      apiStatus: apiStatus.toString(),
      connectionDetails: connectionDetails,
    );
  }

  bool get isHealthy => status == 'HEALTHY';
  
  Color get statusColor {
    final statusUpper = status.toUpperCase();
    switch (statusUpper) {
      case 'HEALTHY':
        return Colors.green;
      case 'DEGRADED':
        return Colors.orange;
      case 'UNHEALTHY':
        return Colors.red;
      case 'UNKNOWN':
        return Colors.grey;
      default:
        if (statusUpper.contains('HEALTHY') || statusUpper.contains('OK')) {
          return Colors.green;
        } else if (statusUpper.contains('DEGRADED') || statusUpper.contains('WARNING')) {
          return Colors.orange;
        } else if (statusUpper.contains('UNHEALTHY') || statusUpper.contains('ERROR')) {
          return Colors.red;
        }
        return Colors.grey;
    }
  }

  String get displayStatus {
    final statusUpper = status.toUpperCase();
    switch (statusUpper) {
      case 'HEALTHY':
        return 'Healthy';
      case 'DEGRADED':
        return 'Degraded';
      case 'UNHEALTHY':
        return 'Unhealthy';
      case 'UNKNOWN':
        return 'Unknown';
      default:
        return status;
    }
  }

  // Helper method to get connection status display
  String get connectionDisplay {
    if (connectionDetails != null) {
      return '${connectionDetails!.databaseConnections}/${connectionDetails!.databaseConnectionLimit} (${connectionDetails!.databaseConnectionUsage.toStringAsFixed(1)}%)';
    }
    return '$activeConnections active';
  }

  // Helper method to get connection status color
  Color get connectionStatusColor {
    if (connectionDetails != null) {
      final usage = connectionDetails!.databaseConnectionUsage;
      if (usage < 70) return Colors.green;
      if (usage < 85) return Colors.orange;
      return Colors.red;
    }
    return Colors.grey;
  }
}

class ConnectionDetails {
  final int databaseConnections;
  final int databaseConnectionLimit;
  final double databaseConnectionUsage;
  final String databaseConnectionStatus;

  ConnectionDetails({
    required this.databaseConnections,
    required this.databaseConnectionLimit,
    required this.databaseConnectionUsage,
    required this.databaseConnectionStatus,
  });

  factory ConnectionDetails.fromJson(Map<String, dynamic> json) {
    return ConnectionDetails(
      databaseConnections: _safeParseInt(json['databaseConnections']),
      databaseConnectionLimit: _safeParseInt(json['databaseConnectionLimit']),
      databaseConnectionUsage: _safeParseDouble(json['databaseConnectionUsage']),
      databaseConnectionStatus: json['databaseConnectionStatus'] ?? 'Unknown',
    );
  }

  static int _safeParseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static double _safeParseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}

class UserListResponse {
  final List<UserModel> users;
  final int totalUsers;
  final int currentPage;
  final int totalPages;

  UserListResponse({
    required this.users,
    required this.totalUsers,
    required this.currentPage,
    required this.totalPages,
  });

  factory UserListResponse.fromJson(Map<String, dynamic> json) {
    final users = (json['users'] as List)
        .map((userJson) => UserModel.fromJson(userJson))
        .toList();
    
    return UserListResponse(
      users: users,
      totalUsers: json['totalUsers'] ?? 0,
      currentPage: json['currentPage'] ?? 1,
      totalPages: json['totalPages'] ?? 1,
    );
  }
}

class LoanPortfolio {
  final double totalPortfolioValue;
  final double activeLoansValue;
  final double repaidLoansValue;
  final double defaultedLoansValue;
  final double paidLoansValue;
  final Map<String, dynamic> portfolioByStatus;
  final Map<String, dynamic> portfolioByMonth;
  final double repaymentRate;
  final double defaultRate;
  final PortfolioPerformance performance;
  final PortfolioSummary summary;

  LoanPortfolio({
    required this.totalPortfolioValue,
    required this.activeLoansValue,
    required this.repaidLoansValue,
    required this.defaultedLoansValue,
    required this.paidLoansValue,
    required this.portfolioByStatus,
    required this.portfolioByMonth,
    required this.repaymentRate,
    required this.defaultRate,
    required this.performance,
    required this.summary,
  });

  factory LoanPortfolio.fromJson(Map<String, dynamic> json) {
    // SAFELY parse all values with null checks
    return LoanPortfolio(
      totalPortfolioValue: _safeParseDouble(json['totalPortfolioValue']),
      activeLoansValue: _safeParseDouble(json['activeLoansValue']),
      repaidLoansValue: _safeParseDouble(json['repaidLoansValue']),
      defaultedLoansValue: _safeParseDouble(json['defaultedLoansValue']),
      paidLoansValue: _safeParseDouble(json['paidLoansValue']),
      portfolioByStatus: Map<String, dynamic>.from(json['portfolioByStatus'] ?? {}),
      portfolioByMonth: Map<String, dynamic>.from(json['portfolioByMonth'] ?? {}),
      repaymentRate: _safeParseDouble(json['repaymentRate']),
      defaultRate: _safeParseDouble(json['defaultRate']),
      performance: PortfolioPerformance.fromJson(json['performance'] ?? {}),
      summary: PortfolioSummary.fromJson(json['summary'] ?? {}),
    );
  }

  static double _safeParseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  // ... rest of your methods
}

class PortfolioPerformance {
  final double approvalRate;
  final double averageLoanSize;
  final double totalDisbursed;
  final double totalOutstanding;
  final double totalCollected;
  final double collectionRate;

  PortfolioPerformance({
    required this.approvalRate,
    required this.averageLoanSize,
    required this.totalDisbursed,
    required this.totalOutstanding,
    required this.totalCollected,
    required this.collectionRate,
  });

  factory PortfolioPerformance.fromJson(Map<String, dynamic> json) {
    return PortfolioPerformance(
      approvalRate: LoanPortfolio._safeParseDouble(json['approvalRate']),
      averageLoanSize: LoanPortfolio._safeParseDouble(json['averageLoanSize']),
      totalDisbursed: LoanPortfolio._safeParseDouble(json['totalDisbursed']),
      totalOutstanding: LoanPortfolio._safeParseDouble(json['totalOutstanding']),
      totalCollected: LoanPortfolio._safeParseDouble(json['totalCollected']),
      collectionRate: LoanPortfolio._safeParseDouble(json['collectionRate']),
    );
  }
}

class PortfolioSummary {
  final int totalLoans;
  final int activeLoans;
  final int paidLoans;
  final int defaultedLoans;
  final int overdueLoans;

  PortfolioSummary({
    required this.totalLoans,
    required this.activeLoans,
    required this.paidLoans,
    required this.defaultedLoans,
    required this.overdueLoans,
  });

  factory PortfolioSummary.fromJson(Map<String, dynamic> json) {
    return PortfolioSummary(
      totalLoans: _safeParseInt(json['totalLoans']),
      activeLoans: _safeParseInt(json['activeLoans']),
      paidLoans: _safeParseInt(json['paidLoans']),
      defaultedLoans: _safeParseInt(json['defaultedLoans']),
      overdueLoans: _safeParseInt(json['overdueLoans']),
    );
  }

  static int _safeParseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}

class RecentActivity {
  final String id;
  final String type;
  final String description;
  final DateTime timestamp;
  final String userId;
  final String userName;
  final Map<String, dynamic>? metadata;

  RecentActivity({
    required this.id,
    required this.type,
    required this.description,
    required this.timestamp,
    required this.userId,
    required this.userName,
    this.metadata,
  });

  factory RecentActivity.fromJson(Map<String, dynamic> json) {
    return RecentActivity(
      id: json['id'],
      type: json['type'],
      description: json['description'],
      timestamp: DateTime.parse(json['timestamp']),
      userId: json['userId'],
      userName: json['userName'],
      metadata: json['metadata'],
    );
  }

  IconData get icon {
    switch (type) {
      case 'USER_REGISTRATION':
        return Icons.person_add;
      case 'LOAN_APPLICATION':
        return Icons.description;
      case 'LOAN_APPROVAL':
        return Icons.check_circle;
      case 'LOAN_DISBURSEMENT':
        return Icons.money;
      case 'REPAYMENT':
        return Icons.payment;
      default:
        return Icons.notifications;
    }
  }

  Color get iconColor {
    switch (type) {
      case 'USER_REGISTRATION':
        return Colors.green;
      case 'LOAN_APPLICATION':
        return Colors.blue;
      case 'LOAN_APPROVAL':
        return Colors.green;
      case 'LOAN_DISBURSEMENT':
        return Colors.orange;
      case 'REPAYMENT':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }
}