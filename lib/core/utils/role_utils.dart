class AppRoles {
  static const String borrower = 'BORROWER';
  static const String loanProvider = 'LOAN_PROVIDER';
  static const String admin = 'ADMIN';
}

class PermissionManager {
  static bool canAccessAdminFeatures(String role) {
    return role == AppRoles.admin;
  }

  static bool canAccessProviderFeatures(String role) {
    return role == AppRoles.loanProvider || role == AppRoles.admin;
  }

  static bool canAccessBorrowerFeatures(String role) {
    return role == AppRoles.borrower || role == AppRoles.loanProvider || role == AppRoles.admin;
  }

  static bool canReviewApplications(String role) {
    return role == AppRoles.loanProvider || role == AppRoles.admin;
  }

  static bool canDisburseLoans(String role) {
    return role == AppRoles.loanProvider || role == AppRoles.admin;
  }

  static bool canManageUsers(String role) {
    return role == AppRoles.admin;
  }

  static bool canViewFinancialReports(String role) {
    return role == AppRoles.loanProvider || role == AppRoles.admin;
  }

  static List<String> getAccessibleRoutes(String role) {
    final routes = ['/dashboard', '/profile', '/edit-profile', '/change-password'];
    
    if (canAccessBorrowerFeatures(role)) {
      routes.addAll([
        '/apply-loan',
        '/my-loans',
        '/my-applications',
        '/application-details',
        '/loan-details',
        '/repayment',
        '/payment-reminders',
        '/bulk-payment',
        '/analytics',
        '/early-repayment',
        '/loan-restructuring',
        '/payment-status',
        '/transactions',
        '/notifications',
      ]);
    }
    
    if (canAccessProviderFeatures(role)) {
      routes.addAll([
        '/provider/dashboard',
        '/provider/applications',
        '/provider/commissions',
        '/provider/settings',
        '/provider/review',
        '/provider/bulk-processing',
        '/provider/disburse',
        '/provider/batch-disbursement',
        '/provider/disbursement-history',
        '/provider/financial-reports',
        '/provider/custom-reports',
      ]);
    }
    
    if (canAccessAdminFeatures(role)) {
      routes.addAll([
        '/admin',
        '/admin/users',
        '/admin/applications',
      ]);
    }
    
    return routes;
  }

  static String getDefaultRoute(String role) {
    if (role == AppRoles.admin) return '/admin';
    if (role == AppRoles.loanProvider) return '/provider/dashboard';
    return '/dashboard';
  }
}