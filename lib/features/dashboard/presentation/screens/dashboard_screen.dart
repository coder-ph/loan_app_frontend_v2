import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/core/widgets/notification_badge.dart';
import 'package:loan_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:loan_app/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:loan_app/features/dashboard/data/models/dashboard_models.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';
import 'package:loan_app/core/utils/app_utils.dart';
import 'package:loan_app/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:loan_app/features/admin/presentation/providers/admin_wallet_provider.dart';
import 'package:loan_app/features/admin/data/models/admin_wallet_models.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Load dashboard data when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(dashboardProvider.notifier).loadDashboardData();
      _loadBorrowerBalanceIfNeeded();
    });
  }

  void _loadBorrowerBalanceIfNeeded() {
    final authState = ref.read(authProvider);
    final user = authState.user;
    // Only load borrower balance for non-admin users
    if (user?.role == 'BORROWER') {
      ref.read(adminWalletProvider.notifier).getBorrowerBalance();
    }
  }

  // Add this method for auto-refresh when screen becomes active
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh data when the screen becomes active again
    _refreshIfStale();
  }

  void _refreshIfStale() {
    final dashboardState = ref.read(dashboardProvider);
    final now = DateTime.now();
    final timeSinceLastUpdate = now.difference(dashboardState.lastUpdated);
    
    // Refresh if data is older than 30 seconds
    if (timeSinceLastUpdate > Duration(seconds: 30)) {
      ref.read(dashboardProvider.notifier).refreshData();
      _loadBorrowerBalanceIfNeeded();
    }
  }

  String _formatCurrency(double amount) {
    return AppUtils.formatCurrency(amount);
  }

  String _formatDate(DateTime date) {
    return AppUtils.formatDate(date);
  }

  bool _isAdminUser() {
    final authState = ref.read(authProvider);
    final user = authState.user;
    return user?.role == 'ADMIN' || user?.role == 'LOAN_PROVIDER';
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final dashboardState = ref.watch(dashboardProvider);
    final user = authState.user;
    final borrowerBalance = ref.watch(adminWalletProvider.select((state) => state.borrowerBalance));

    // Auto-refresh when data is stale
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshIfStale();
    });

    return Scaffold(
      backgroundColor: AppTheme.primaryColor,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(
              top: 60.0, 
              left: 24.0,
              right: 24.0,
              bottom: 32.0,
            ),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // App Bar Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Welcome Text
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome back,',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          user?.firstName ?? 'User',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    
                    // Action Icons
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.person, color: Colors.white),
                          onPressed: () {
                            context.push('/profile');
                          },
                        ),
                        Consumer(
                          builder: (context, ref, child) {
                            final notificationsState = ref.watch(notificationsProvider);
                            return NotificationBadge(
                              count: notificationsState.unreadCount,
                              child: IconButton(
                                icon: const Icon(Icons.notifications, color: Colors.white),
                                onPressed: () {
                                  context.push('/notifications');
                                },
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                
                const SizedBox(height: 24),
                
                // Financial Overview Text
                const Text(
                  'Financial Overview',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () {
                    context.push('/analytics');
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white),
                  ),
                  child: const Text('View Analytics'),
                ),
                                
                const SizedBox(height: 32),
                
                // Quick Stats Row
                if (dashboardState.stats != null && !dashboardState.isLoading)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildQuickStat(
                        'Active Loans',
                        dashboardState.stats!.activeLoans.toString(),
                        Icons.credit_card,
                      ),
                      _buildQuickStat(
                        'Total Borrowed',
                        _formatCurrency(dashboardState.stats!.totalBorrowed),
                        Icons.trending_up,
                      ),
                      _buildQuickStat(
                        'Amount Paid',
                        _formatCurrency(dashboardState.stats!.totalPaid),
                        Icons.payments,
                      ),
                    ],
                  ),
              ],
            ),
          ),
          
          // Main Content Area
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: RefreshIndicator(
                onRefresh: () async {
                  await ref.read(dashboardProvider.notifier).refreshData();
                  if (!_isAdminUser()) {
                    await ref.read(adminWalletProvider.notifier).getBorrowerBalance();
                  }
                },
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Loading State
                      if (dashboardState.isLoading) ...[
                        const Center(child: CircularProgressIndicator()),
                        const SizedBox(height: 20),
                        const Center(child: Text('Loading your data...')),
                      ],

                      // Error State
                      if (dashboardState.error != null && !dashboardState.isLoading) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline, color: Colors.red.shade600),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  dashboardState.error!,
                                  style: TextStyle(color: Colors.red.shade800),
                                ),
                              ),
                              IconButton(
                                icon: Icon(Icons.refresh, color: Colors.red.shade600),
                                onPressed: () => ref.read(dashboardProvider.notifier).loadDashboardData(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      
                      if (dashboardState.stats != null && !dashboardState.isLoading) ...[
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          children: [
                            _buildStatCard(
                              context, 
                              'Total Applications',
                              dashboardState.stats!.totalApplications.toString(),
                              Icons.description,
                            ),
                            _buildStatCard(
                              context, 
                              'Total Loans',
                              dashboardState.stats!.totalLoans.toString(),
                              Icons.account_balance_wallet,
                            ),
                            _buildStatCard(
                              context, 
                              'Remaining Balance',
                              _formatCurrency(dashboardState.stats!.remainingBalance),
                              Icons.balance,
                            ),
                            _buildStatCard(
                              context, 
                              'Progress',
                              '${((dashboardState.stats!.totalPaid / (dashboardState.stats!.totalBorrowed > 0 ? dashboardState.stats!.totalBorrowed : 1)) * 100).toStringAsFixed(1)}%',
                              Icons.bar_chart,
                            ),
                          ],
                        ),
                        
                        // Borrower Balance Card (for non-admin users)
                        if (!_isAdminUser() && borrowerBalance != null) ...[
                          const SizedBox(height: 32),
                          Card(
                            elevation: 2,
                            color: Colors.blue.shade50,
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.account_balance_wallet, color: AppTheme.primaryColor),
                                      const SizedBox(width: 12),
                                      Text(
                                        'Available Balance',
                                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _formatCurrency(borrowerBalance.availableBalance),
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Total Borrowed: ${_formatCurrency(borrowerBalance.totalBorrowed)}',
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        'Total Repaid: ${_formatCurrency(borrowerBalance.totalRepaid)}',
                                        style: TextStyle(
                                          color: Colors.green.shade600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],

                        // Borrower Loans Section (for non-admin users)
                        if (!_isAdminUser() && borrowerBalance != null && borrowerBalance.loans.isNotEmpty) ...[
                          const SizedBox(height: 32),
                          Text(
                            'My Loans',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 16),
                          ...borrowerBalance.loans.map((loan) => 
                            _buildLoanCard(context, loan)
                          ).toList(),
                        ],
                        
                        const SizedBox(height: 32),
                      ],

                      
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PrimaryButton(
                            text: 'Apply for Loan',
                            onPressed: () {
                              context.push('/apply-loan');
                            },
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton(
                            onPressed: () {
                              context.push('/my-applications');
                            },
                            child: const Text('View My Applications'),
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton(
                            onPressed: () {
                              context.push('/my-loans');
                            },
                            child: const Text('View My Loans'),
                          ),
                        ],
                      ),

                      // Admin Tools Section (Only for Admin/Loan Provider users)
                      if (_isAdminUser()) ...[
                        const SizedBox(height: 32),
                        Text(
                          'Admin Tools',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 16),
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.5,
                          children: [
                            _buildAdminActionCard(
                              'Admin Dashboard',
                              Icons.dashboard,
                              Colors.purple,
                              () => context.go('/admin'),
                            ),
                            _buildAdminActionCard(
                              'Admin Wallet',
                              Icons.account_balance_wallet,
                              Colors.blue,
                              () => context.go('/admin/wallet'),
                            ),
                            _buildAdminActionCard(
                              'Manage Users',
                              Icons.people,
                              Colors.blueAccent,
                              () => context.go('/admin/users'),
                            ),
                            _buildAdminActionCard(
                              'Loan Applications',
                              Icons.description,
                              Colors.orange,
                              () => context.go('/admin/applications'),
                            ),
                            _buildAdminActionCard(
                              'Pending Disbursements',
                              Icons.payments,
                              Colors.green,
                              () => context.go('/admin/pending-disbursements'),
                            ),
                            _buildAdminActionCard(
                              'System Analytics',
                              Icons.analytics,
                              Colors.teal,
                              () => context.push('/analytics'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                      ],

                      // Recent Applications Section
                      if (dashboardState.recentApplications.isNotEmpty) ...[
                        const SizedBox(height: 32),
                        Text(
                          'Recent Applications',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 16),
                        ...dashboardState.recentApplications.map((application) => 
                          _buildApplicationCard(context, application)
                        ).toList(),
                        const SizedBox(height: 16),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {
                              context.push('/my-applications');
                            },
                            child: const Text('View All Applications'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoanCard(BuildContext context, LoanBalance loan) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Ksh ${loan.principalAmount.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getStatusColor(loan.status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _getStatusColor(loan.status)),
                  ),
                  child: Text(
                    loan.status.replaceAll('_', ' '),
                    style: TextStyle(
                      color: _getStatusColor(loan.status),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (loan.principalAmount > 0)
              LinearProgressIndicator(
                value: loan.amountPaid / loan.principalAmount,
                backgroundColor: Colors.grey.shade200,
                color: AppTheme.primaryColor,
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Paid: Ksh ${loan.amountPaid.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: Colors.green.shade600,
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
                Text(
                  'Remaining: Ksh ${loan.remainingBalance.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            if (loan.disbursedAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Disbursed: ${_formatDate(loan.disbursedAt!)}',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
        return Colors.green;
      case 'PENDING_DISBURSEMENT':
        return Colors.orange;
      case 'PAID':
        return Colors.blue;
      case 'OVERDUE':
        return Colors.red;
      case 'DEFAULTED':
        return Colors.red.shade800;
      default:
        return Colors.grey;
    }
  }

  Widget _buildQuickStat(String title, String value, IconData icon) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          title,
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppTheme.primaryColor),
            const SizedBox(height: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminActionCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildApplicationCard(BuildContext context, LoanApplication application) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'KSh ${application.amount.toStringAsFixed(0)}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: application.statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: application.statusColor),
                  ),
                  child: Text(
                    application.statusDisplay,
                    style: TextStyle(
                      color: application.statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              application.purpose,
              style: Theme.of(context).textTheme.bodyMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Text(
              '${application.term} months • Applied on ${_formatDate(application.createdAt)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}