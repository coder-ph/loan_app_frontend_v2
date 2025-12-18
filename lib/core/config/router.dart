
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import 'package:loan_app/features/auth/presentation/screens/login_screen.dart';
import 'package:loan_app/features/auth/presentation/screens/register_screen.dart';
import 'package:loan_app/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:loan_app/features/auth/presentation/screens/verify_reset_code_screen.dart';
import 'package:loan_app/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:loan_app/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:loan_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:loan_app/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:loan_app/features/profile/presentation/screens/personal_information_screen.dart';
import 'package:loan_app/features/profile/presentation/screens/change_password_screen.dart';
import 'package:loan_app/features/loans/presentation/screens/apply_loan_screen.dart';
import 'package:loan_app/features/loans/presentation/screens/my_loans_screen.dart';
import 'package:loan_app/features/loans/presentation/screens/my_applications_screen.dart';
import 'package:loan_app/features/loans/presentation/screens/application_details_screen.dart';
import 'package:loan_app/features/loans/presentation/screens/loan_details_screen.dart';
import 'package:loan_app/features/loans/data/models/loan_models.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart'; 
import 'package:loan_app/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:loan_app/features/repayments/presentation/screens/repayment_screen.dart';
import 'package:loan_app/features/repayments/presentation/screens/payment_status_screen.dart';
import 'package:loan_app/features/repayments/presentation/screens/loan_repayment_history_screen.dart';
import 'package:loan_app/features/repayments/presentation/screens/transactions_screen.dart';
import 'package:loan_app/features/repayments/data/models/repayment_models.dart';
import 'package:loan_app/features/analytics/presentation/screens/analytics_dashboard.dart';
import 'package:loan_app/features/loans_advanced/presentation/screens/early_repayment_calculator.dart';
import 'package:loan_app/features/loans_advanced/presentation/screens/loan_restructuring.dart';
import 'package:loan_app/features/reminders/presentation/screens/payment_reminders_screen.dart';
import 'package:loan_app/features/reminders/presentation/screens/bulk_payment_screen.dart';

import 'package:loan_app/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:loan_app/features/admin/presentation/screens/user_management_screen.dart';
import 'package:loan_app/features/admin/presentation/screens/loan_applications_screen.dart';
import 'package:loan_app/features/loans_advanced/presentation/screens/provider_dashboard_screen.dart';
import 'package:loan_app/features/loans_advanced/presentation/screens/provider_applications_screen.dart';
import 'package:loan_app/features/loans_advanced/presentation/screens/provider_commissions_screen.dart';
import 'package:loan_app/features/loans_advanced/presentation/screens/provider_settings_screen.dart';
import 'package:loan_app/features/loans_advanced/presentation/screens/application_review_screen.dart';
import 'package:loan_app/features/loans_advanced/presentation/screens/bulk_processing_screen.dart';
import 'package:loan_app/features/loans_advanced/presentation/screens/loan_disbursement_screen.dart';
import 'package:loan_app/features/loans_advanced/presentation/screens/batch_disbursement_screen.dart';
import 'package:loan_app/features/loans_advanced/presentation/screens/disbursement_history_screen.dart';
import 'package:loan_app/features/loans_advanced/presentation/screens/financial_reports_screen.dart';
import 'package:loan_app/features/loans_advanced/presentation/screens/custom_report_screen.dart';
import 'package:loan_app/core/utils/role_utils.dart';
import 'package:loan_app/core/utils/audit_logger.dart';
import 'package:loan_app/features/dashboard/presentation/screens/optimized_dashboard_screen.dart';
import 'package:loan_app/features/settings/presentation/screens/advanced_settings_screen.dart';
import 'package:loan_app/features/settings/presentation/screens/installation_screen.dart';
import 'package:loan_app/features/admin/presentation/screens/admin_wallet_screen.dart';
import 'package:loan_app/features/admin/presentation/screens/pending_disbursements_screen.dart';
import 'package:loan_app/core/config/navigation_observer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


class AppRouter {
  static Future<String?> redirect(BuildContext context, GoRouterState state) async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('auth_token');
  final userData = prefs.getString('user_data');
  
  final isAuth = token != null && userData != null;
  final isAuthPage = state.uri.path.startsWith('/login') || 
                     state.uri.path.startsWith('/register') ||
                     state.uri.path.startsWith('/forgot-password') ||
                     state.uri.path.startsWith('/verify-reset-code') ||
                     state.uri.path.startsWith('/reset-password');
  
  // If not authenticated and trying to access protected route, redirect to login
  if (!isAuth && !isAuthPage) {
    AuditLogger.logSecurityEvent(
      eventType: 'UNAUTHENTICATED_ACCESS_ATTEMPT',
      description: 'User attempted to access ${state.uri.path} without authentication',
    );
    return '/login';
  }
  
  // If authenticated, get user role
  if (isAuth) {
    try {
      final userMap = json.decode(userData!);
      final userRole = userMap['role'] ?? 'BORROWER';
      
      // 🚨 CRITICAL: Force admin users away from borrower dashboard
      if (userRole == 'ADMIN' && state.uri.path == '/dashboard') {
        return '/admin';
      }
      
      // Force provider users away from borrower dashboard
      if (userRole == 'LOAN_PROVIDER' && state.uri.path == '/dashboard') {
        return '/provider/dashboard';
      }
      
      // If authenticated and on auth page (except forgot password), redirect to appropriate dashboard
      if (isAuthPage) {
        // Allow access to forgot password flow even when authenticated
        if (state.uri.path.startsWith('/forgot-password') || 
            state.uri.path.startsWith('/verify-reset-code') ||
            state.uri.path.startsWith('/reset-password')) {
          return null; // Allow access to forgot password flow
        }
        
        return PermissionManager.getDefaultRoute(userRole);
      }
      
      // Check role-based access for protected routes
      if (!isAuthPage) {
        final currentPath = state.uri.path;
        
        // Check if user has permission to access this route
        if (!_hasRoutePermission(currentPath, userRole)) {
          AuditLogger.logSecurityEvent(
            eventType: 'UNAUTHORIZED_ACCESS_ATTEMPT',
            description: 'User with role $userRole attempted to access $currentPath',
            userId: userMap['id'],
          );
          
          // Redirect to appropriate dashboard based on role
          return PermissionManager.getDefaultRoute(userRole);
        }
      }
    } catch (e) {
      // If user data is corrupted, log out and redirect to login
      await prefs.remove('auth_token');
      await prefs.remove('user_data');
      return '/login';
    }
  }
  
  return null;
}

  static bool _hasRoutePermission(String path, String userRole) {
    // Public routes that all authenticated users can access
    final publicRoutes = [
      '/dashboard', '/install', '/profile', '/edit-profile', '/change-password', 
      '/notifications', '/advanced-settings', '/personal-information'
    ];
    
    if (publicRoutes.contains(path)) {
      return true;
    }
    
    // Borrower routes
    final borrowerRoutes = [
      '/apply-loan', '/my-loans', '/my-applications', '/application-details',
      '/loan-details', '/repayment', '/payment-reminders', '/bulk-payment',
      '/analytics', '/early-repayment', '/loan-restructuring', '/payment-status',
      '/transactions', 'repayment-history'
    ];
    
    if (borrowerRoutes.contains(path) && PermissionManager.canAccessBorrowerFeatures(userRole)) {
      return true;
    }
    
    // Provider routes
    final providerRoutes = [
      '/provider/dashboard', '/provider/applications', '/provider/commissions',
      '/provider/settings', '/provider/bulk-processing', '/provider/disbursement-history',
      '/provider/financial-reports', '/provider/custom-reports'
    ];
    
    if (providerRoutes.contains(path) && PermissionManager.canAccessProviderFeatures(userRole)) {
      return true;
    }
    
    // Provider routes with parameters
    if (path.startsWith('/provider/review/') && PermissionManager.canAccessProviderFeatures(userRole)) {
      return true;
    }
    
    if (path.startsWith('/provider/disburse/') && PermissionManager.canAccessProviderFeatures(userRole)) {
      return true;
    }
    
    final adminAdvancedRoutes = ['/admin/pending-disbursements'];
    if (adminAdvancedRoutes.contains(path) && PermissionManager.canAccessAdminFeatures(userRole)) {
      return true;
    }
    // Admin routes
    final adminRoutes = ['/admin', '/admin/users', '/admin/applications', '/admin/wallet'];
    if (adminRoutes.contains(path) && PermissionManager.canAccessAdminFeatures(userRole)) {
      return true;
    }
    
    // Batch disbursement requires provider or admin role
    if (path == '/provider/batch-disbursement' && PermissionManager.canDisburseLoans(userRole)) {
      return true;
    }
    
    return false;
  }

  // FIXED: Accept WidgetRef, not ProviderRef<GoRouter>
  static GoRouter createRouter(Ref ref) {
    return GoRouter(
      redirect: (context, state) async{
        return await redirect(context, state);
      },
      routes: [
        // Public routes (no authentication required)
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/forgot-password',
          builder: (context, state) => const ForgotPasswordScreen(),
        ),
        GoRoute(
          path: '/verify-reset-code',
          builder: (context, state) => const VerifyResetCodeScreen(),
        ),
        GoRoute(
          path: '/reset-password',
          builder: (context, state) => const ResetPasswordScreen(),
        ),
        
        // Protected routes (authentication required)
        GoRoute(
          path: '/advanced-settings',
          builder: (context, state) => const AdvancedSettingsScreen(),
        ),
        GoRoute(
          path: '/personal-information',
          builder: (context, state) => const PersonalInformationScreen(),
        ),
        GoRoute(
          path: '/install',
          builder: (context, state) => const InstallationScreen(),
        ),
        
        // Borrower routes
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const OptimizedDashboardScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
        GoRoute(
          path: '/edit-profile',
          builder: (context, state) => const EditProfileScreen(),
        ),
        GoRoute(
          path: '/change-password',
          builder: (context, state) => const ChangePasswordScreen(),
        ),
        GoRoute(
          path: '/apply-loan',
          builder: (context, state) => const ApplyLoanScreen(),
        ),
        GoRoute(
          path: '/my-loans',
          builder: (context, state) => const MyLoansScreen(),
        ),
        GoRoute(
          path: '/my-applications',
          builder: (context, state) => const MyApplicationsScreen(),
        ),
        GoRoute(
          path: '/application-details',
          builder: (context, state) {
            final application = state.extra as LoanApplication;
            return ApplicationDetailsScreen(application: application);
          },
        ),
        GoRoute(
          path: '/loan-details',
          builder: (context, state) {
            final loanId = state.extra as String;
            return LoanDetailsScreen(loanId: loanId);
          },
        ),
        GoRoute(
          path: '/notifications',
          builder: (context, state) => const NotificationsScreen(),
        ),
        GoRoute(
          path: '/repayment',
          builder: (context, state) {
            final loan = state.extra as Loan;
            return RepaymentScreen(loan: loan);
          },
        ),
        GoRoute(
          path: '/payment-reminders',
          builder: (context, state) => const PaymentRemindersScreen(),
        ),
        GoRoute(
          path: '/bulk-payment',
          builder: (context, state) => const BulkPaymentScreen(),
        ),
        GoRoute(
          path: '/analytics',
          builder: (context, state) => const AnalyticsDashboard(),
        ),
        GoRoute(
          path: '/early-repayment',
          builder: (context, state) {
            final loanId = state.extra as String;
            return EarlyRepaymentCalculator(loanId: loanId);
          },
        ),
        GoRoute(
          path: '/loan-restructuring',
          builder: (context, state) {
            final loanId = state.extra as String;
            return LoanRestructuringScreen(loanId: loanId);
          },
        ),
        GoRoute(
          path: '/payment-status',
          builder: (context, state) {
            final repaymentResponse = state.extra as RepaymentResponse;
            return PaymentStatusScreen(repaymentResponse: repaymentResponse);
          },
        ),
        GoRoute(
          path: '/transactions',
          builder: (context, state) => const TransactionsScreen(),
        ),
        GoRoute(
          path: '/admin/wallet',
          builder: (context, state) => const AdminWalletScreen(),
        ),

        
        GoRoute(
          path: '/admin/pending-disbursements',
          builder: (context, state) => const PendingDisbursementsScreen(), 
        ),
        // Provider routes
        GoRoute(
          path: '/provider/dashboard',
          builder: (context, state) => const ProviderDashboardScreen(),
        ),
        GoRoute(
          path: '/provider/applications',
          builder: (context, state) => const ProviderApplicationsScreen(),
        ),
        GoRoute(
          path: '/provider/commissions',
          builder: (context, state) => const ProviderCommissionsScreen(),
        ),
        GoRoute(
          path: '/provider/settings',
          builder: (context, state) => const ProviderSettingsScreen(),
        ),
        GoRoute(
          path: '/provider/review/:id',
          builder: (context, state) {
            final applicationId = state.pathParameters['id']!;
            return ApplicationReviewScreen(applicationId: applicationId);
          },
        ),
        GoRoute(
          path: '/provider/bulk-processing',
          builder: (context, state) => const BulkProcessingScreen(),
        ),
        GoRoute(
          path: '/provider/disburse/:loanId',
          builder: (context, state) {
            final loanId = state.pathParameters['loanId']!;
            return LoanDisbursementScreen(loanId: loanId);
          },
        ),
        GoRoute(
          path: '/provider/batch-disbursement',
          builder: (context, state) => const BatchDisbursementScreen(),
        ),
        GoRoute(
          path: '/provider/disbursement-history',
          builder: (context, state) => const DisbursementHistoryScreen(),
        ),
        GoRoute(
          path: '/provider/financial-reports',
          builder: (context, state) => const FinancialReportsScreen(),
        ),
        GoRoute(
          path: '/provider/custom-reports',
          builder: (context, state) => const CustomReportScreen(),
        ),
        
        // Admin routes
        GoRoute(
          path: '/admin',
          builder: (context, state) => const AdminDashboardScreen(),
        ),
        GoRoute(
          path: '/admin/users',
          builder: (context, state) => const UserManagementScreen(),
        ),
        GoRoute(
          path: '/admin/applications',
          builder: (context, state) => const LoanApplicationsScreen(),
        ),
        
        // Default route
        GoRoute(
          path: '/',
          redirect: (context, state) => '/dashboard',
        ),
      ],
      // Add navigation observer for session tracking
      observers: [
        SessionNavigationObserver(ref),
      ],
    );
  }
}


final routerProvider = Provider<GoRouter>((ref) {
  return AppRouter.createRouter(ref);
});
