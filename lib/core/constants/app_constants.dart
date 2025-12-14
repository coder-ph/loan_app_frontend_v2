
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConstants {
  static const String appName = 'LoanApp';
  static const String appVersion = '1.0.0';
  
  // API Configuration
  static String get apiBaseUrl => dotenv.get('apiBaseUrl');
  // Storage Keys
  static const String authTokenKey = 'auth_token';
  static const String userDataKey = 'user_data';
  static const String fcmTokenKey = 'fcm_token';
  static const String privacySettingsKey = 'privacy_settings';
  
  // Security Constants
  static const int maxLoginAttempts = 5;
  static const Duration loginTimeout = Duration(minutes: 30);
  static const Duration sessionTimeout = Duration(hours: 24);
  
  // Rate Limiting
  static const int apiRateLimit = 100; // requests per minute
  static const int paymentRateLimit = 10; // payments per minute
  
  // Data Privacy
  static const int autoLogoutDefaultMinutes = 30;
  static const bool dataMaskingEnabled = true;

  static const int defaultPageSize = 10;
  static const int notificationsPageSize = 20;

  static const double minLoanAmount = 1000.0;
  static const double maxLoanAmount = 1000000.0;
  static const double defaultInterestRate = 0.2; // 20%
  static const double defaultPenaltyRate = 0.05; // 5%
  
  // Date Formats
  static const String displayDateFormat = 'dd/MM/yyyy';
  static const String apiDateFormat = 'yyyy-MM-dd';
  
  // Notification Types
  static const List<String> loanNotificationTypes = [
    'LOAN_APPLICATION_APPROVED',
    'LOAN_APPLICATION_REJECTED',
    'LOAN_APPLICATION_AMENDED',
    'LOAN_DISBURSED',
    'REPAYMENT_RECEIVED',
    'PAYMENT_DUE',
  ];
  
  // Audit Logging
  static const int maxAuditLogs = 1000;
  static const Duration auditLogFlushInterval = Duration(minutes: 5);
}

class RouteConstants {
  // Public routes
  static const String login = '/login';
  static const String register = '/register';
  
  // Borrower routes
  static const String dashboard = '/dashboard';
  static const String profile = '/profile';
  static const String applyLoan = '/apply-loan';
  static const String myLoans = '/my-loans';
  static const String myApplications = '/my-applications';
  
  // Provider routes
  static const String providerDashboard = '/provider/dashboard';
  static const String providerApplications = '/provider/applications';
  static const String providerCommissions = '/provider/commissions';
  
  // Admin routes
  static const String adminDashboard = '/admin';
  static const String userManagement = '/admin/users';
  static const String adminApplications = '/admin/applications';
}