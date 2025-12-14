import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async'; 
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/core/widgets/notification_badge.dart';
import 'package:loan_app/core/widgets/optimized_list.dart';
import 'package:loan_app/core/utils/performance_utils.dart';
import 'package:loan_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:loan_app/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:loan_app/features/dashboard/data/models/dashboard_models.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';
import 'package:loan_app/core/utils/app_utils.dart';
import 'package:loan_app/features/notifications/presentation/providers/notifications_provider.dart';

class OptimizedDashboardScreen extends ConsumerStatefulWidget {
  const OptimizedDashboardScreen({super.key});

  @override
  ConsumerState<OptimizedDashboardScreen> createState() => _OptimizedDashboardScreenState();
}

class _OptimizedDashboardScreenState extends ConsumerState<OptimizedDashboardScreen> {
  final _refreshKey = GlobalKey<RefreshIndicatorState>();
  final Debouncer _debouncer = Debouncer(milliseconds: 300);
  Timer? _notificationRefreshTimer;

  @override
  void initState() {
    super.initState();
    
    // Silent background refresh for notifications only (every 2 minutes)
    _notificationRefreshTimer = Timer.periodic(const Duration(minutes: 2), (timer) {
      ref.read(notificationsProvider.notifier).refreshUnreadCount();
    });
    
    // Initial load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      PerformanceUtils.measurePerformance(
        'Dashboard Initial Load',
        () => ref.read(dashboardProvider.notifier).loadDashboardData(),
      );
      // Initial notification count load
      ref.read(notificationsProvider.notifier).refreshUnreadCount();
    });
  }

  @override
  void dispose() {
    _notificationRefreshTimer?.cancel();
    _debouncer.dispose();
    super.dispose();
  }

  String _formatCurrency(double amount) {
    return AppUtils.formatCurrency(amount);
  }

  bool _isAdminUser() {
    final authState = ref.read(authProvider);
    final user = authState.user;
    return user?.role == 'ADMIN' || user?.role == 'LOAN_PROVIDER';
  }

  Future<void> _refreshData() async {
    return PerformanceUtils.measurePerformance(
      'Dashboard Refresh',
      () => ref.read(dashboardProvider.notifier).refreshData(),
    );
  }

  void _navigateTo(String route) {
    _debouncer.run(() {
      context.push(route);
    });
  }

  @override
  Widget build(BuildContext context) {
    PerformanceUtils.avoidJank();
    
    final authState = ref.watch(authProvider);
    final dashboardState = ref.watch(dashboardProvider);
    final user = authState.user;

    // 🚨 CRITICAL FIX: Redirect admin users to admin dashboard
    if (user?.role == 'ADMIN') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.go('/admin');
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    
    // 🚨 CRITICAL FIX: Redirect provider users to provider dashboard
    if (user?.role == 'LOAN_PROVIDER') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.go('/provider/dashboard');
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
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
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.person, color: Colors.white),
                          onPressed: () => _navigateTo('/profile'),
                        ),
                        Consumer(
                          builder: (context, ref, child) {
                            final unreadCount = ref.watch(notificationsProvider.select((state) => state.unreadCount));
                            final isRefreshing = ref.watch(notificationsProvider.select((state) => state.isRefreshingUnreadCount));
                            
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                IconButton(
                                  icon: isRefreshing 
                                      ? SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        )
                                      : const Icon(Icons.notifications, color: Colors.white),
                                  onPressed: () {
                                    // Refresh count when opening notifications
                                    ref.read(notificationsProvider.notifier).refreshUnreadCount();
                                    _navigateTo('/notifications');
                                  },
                                ),
                                if (unreadCount > 0) 
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.5,
                                        ),
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 16,
                                        minHeight: 16,
                                      ),
                                      child: Text(
                                        unreadCount > 99 ? '99+' : unreadCount.toString(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 8,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh, color: Colors.white),
                          onPressed: () {
                            // Manual refresh only when user requests it
                            ref.read(dashboardProvider.notifier).refreshData();
                            ref.read(notificationsProvider.notifier).refreshUnreadCount();
                          },
                          tooltip: 'Refresh Dashboard',
                        ),
                      ],
                    ),
                  ],
                ),
                
                const SizedBox(height: 24),
                
                const Text(
                  'Here\'s your financial overview',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => _navigateTo('/analytics'),
                  child: const Text('View Analytics'),
                ),
                                
                const SizedBox(height: 32),
                
                if (dashboardState.stats != null && !dashboardState.isLoading)
                  _QuickStatsRow(
                    stats: dashboardState.stats!,
                    formatCurrency: _formatCurrency,
                  ),
                if (dashboardState.isLoading)
                  _QuickStatsLoading(),
              ],
            ),
          ),
          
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
                key: _refreshKey,
                onRefresh: _refreshData,
                child: _DashboardContent(
                  dashboardState: dashboardState,
                  isAdminUser: _isAdminUser(),
                  onNavigate: _navigateTo,
                  formatCurrency: _formatCurrency,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickStatsLoading extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildLoadingStat(),
        _buildLoadingStat(),
        _buildLoadingStat(),
      ],
    );
  }

  Widget _buildLoadingStat() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.credit_card, color: Colors.white, size: 24),
        ),
        const SizedBox(height: 8),
        Container(
          width: 40,
          height: 16,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.5),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 60,
          height: 12,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.3),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ],
    );
  }
}

class _QuickStatsRow extends StatelessWidget {
  final DashboardStats stats;
  final String Function(double) formatCurrency;

  const _QuickStatsRow({
    required this.stats,
    required this.formatCurrency,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildQuickStat(
          'Active Loans',
          stats.activeLoans.toString(),
          Icons.credit_card,
        ),
        _buildQuickStat(
          'Total Borrowed',
          formatCurrency(stats.totalBorrowed),
          Icons.trending_up,
        ),
        _buildQuickStat(
          'Amount Paid',
          formatCurrency(stats.totalPaid),
          Icons.payments,
        ),
      ],
    );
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
}

class _DashboardContent extends StatelessWidget {
  final DashboardState dashboardState;
  final bool isAdminUser;
  final Function(String) onNavigate;
  final String Function(double) formatCurrency;

  const _DashboardContent({
    required this.dashboardState,
    required this.isAdminUser,
    required this.onNavigate,
    required this.formatCurrency,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(24.0),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              if (dashboardState.isLoading) _LoadingState(),

              if (dashboardState.error != null && !dashboardState.isLoading) 
                _ErrorState(error: dashboardState.error!),

              if (dashboardState.stats != null && !dashboardState.isLoading)
                _StatsGrid(
                  stats: dashboardState.stats!,
                  formatCurrency: formatCurrency,
                ),

              _QuickActions(onNavigate: onNavigate),

              if (isAdminUser) _AdminToolsSection(onNavigate: onNavigate),

              if (dashboardState.recentApplications.isNotEmpty)
                _RecentApplicationsSection(
                  applications: dashboardState.recentApplications,
                  onNavigate: onNavigate,
                ),

              const SizedBox(height: 32),
            ]),
          ),
        ),
      ],
    );
  }
}

class _LoadingState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Center(child: CircularProgressIndicator()),
        SizedBox(height: 20),
        Center(child: Text('Loading your data...')),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String error;

  const _ErrorState({required this.error});

  @override
  Widget build(BuildContext context) {
    return Container(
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
              error,
              style: TextStyle(color: Colors.red.shade800),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final DashboardStats stats;
  final String Function(double) formatCurrency;

  const _StatsGrid({
    required this.stats,
    required this.formatCurrency,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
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
              stats.totalApplications.toString(),
              Icons.description,
            ),
            _buildStatCard(
              context,
              'Total Loans',
              stats.totalLoans.toString(),
              Icons.account_balance_wallet,
            ),
            _buildStatCard(
              context,
              'Remaining Balance',
              formatCurrency(stats.remainingBalance),
              Icons.balance,
            ),
            _buildStatCard(
              context,
              'Progress',
              '${((stats.totalPaid / (stats.totalBorrowed > 0 ? stats.totalBorrowed : 1)) * 100).toStringAsFixed(1)}%',
              Icons.bar_chart,
            ),
          ],
        ),
        const SizedBox(height: 32),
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
}

class _QuickActions extends StatelessWidget {
  final Function(String) onNavigate;

  const _QuickActions({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PrimaryButton(
          text: 'Apply for Loan',
          onPressed: () => onNavigate('/apply-loan'),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () => onNavigate('/my-applications'),
          child: const Text('View My Applications'),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () => onNavigate('/my-loans'),
          child: const Text('View My Loans'),
        ),
      ],
    );
  }
}

class _AdminToolsSection extends StatelessWidget {
  final Function(String) onNavigate;

  const _AdminToolsSection({required this.onNavigate});

  // ADD THIS MISSING METHOD:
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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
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
              () => onNavigate('/admin'),
            ),
            _buildAdminActionCard(
              'Manage Users',
              Icons.people,
              Colors.blue,
              () => onNavigate('/admin/users'),
            ),
            _buildAdminActionCard(
              'Loan Applications',
              Icons.description,
              Colors.orange,
              () => onNavigate('/admin/applications'),
            ),
            _buildAdminActionCard(
              'System Analytics',
              Icons.analytics,
              Colors.green,
              () => onNavigate('/analytics'),
            ),
          ],
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}

class _RecentApplicationsSection extends StatelessWidget {
  final List<LoanApplication> applications;
  final Function(String) onNavigate;

  const _RecentApplicationsSection({
    required this.applications,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 32),
        Text(
          'Recent Applications',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        ...applications.take(3).map((application) => 
          _ApplicationCard(application: application)
        ).toList(),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => onNavigate('/my-applications'),
            child: const Text('View All Applications'),
          ),
        ),
      ],
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  final LoanApplication application;

  const _ApplicationCard({required this.application});

  @override
  Widget build(BuildContext context) {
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

  String _formatDate(DateTime date) {
    return AppUtils.formatDate(date);
  }
}