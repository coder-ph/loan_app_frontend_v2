import 'dart:async'; // ADD THIS IMPORT for Timer
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/features/admin/presentation/providers/admin_provider.dart';
import 'package:loan_app/features/admin/data/models/admin_models.dart';
import 'package:loan_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:loan_app/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:loan_app/features/notifications/data/models/notification_models.dart'; // ADD THIS

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  Timer? _notificationTimer;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(adminProvider.notifier).refreshAllData();
      // Load notifications for admin
      ref.read(notificationsProvider.notifier).refreshNotifications();
      
      // Start periodic notification check (every 30 seconds)
      _notificationTimer = Timer.periodic(const Duration(seconds: 45), (timer) {
        if (mounted) {
          ref.read(notificationsProvider.notifier).refreshUnreadCount();
        }
      });
    });
  }

  @override
  void dispose() {
    _notificationTimer?.cancel();
    super.dispose();
  }

  void _navigateToUserManagement() {
    context.push('/admin/users');
  }

  void _navigateToLoanApplications() {
    context.push('/admin/applications');
  }

  void _navigateToSystemSettings() {
    context.push('/admin/settings');
  }

  void _navigateToAdminWallet() {
    context.push('/admin/wallet');
  }

  void _navigateToNotifications() {
    context.push('/notifications');
  }

  void _refreshData() {
    ref.read(adminProvider.notifier).refreshAllData();
    ref.read(notificationsProvider.notifier).refreshNotifications();
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
      if (mounted) {
        context.go('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminState = ref.watch(adminProvider);
    final authState = ref.watch(authProvider);
    final notificationState = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          // NOTIFICATION BELL WITH BADGE
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications),
                onPressed: _navigateToNotifications,
                tooltip: 'Notifications',
              ),
              if (notificationState.unreadCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      notificationState.unreadCount > 99 
                          ? '99+' 
                          : notificationState.unreadCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          // Admin Wallet button in app bar
          IconButton(
            icon: const Icon(Icons.account_balance_wallet),
            onPressed: _navigateToAdminWallet,
            tooltip: 'Admin Wallet',
          ),
          // User info and logout in app bar
          if (authState.user != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Row(
                children: [
                  // User avatar or initials
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.3),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        authState.user!.firstName[0].toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // User name
                  Text(
                    '${authState.user!.firstName} ${authState.user!.lastName}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
              ),
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshData,
            tooltip: 'Refresh Data',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'notifications':
                  _navigateToNotifications();
                  break;
                case 'users':
                  _navigateToUserManagement();
                  break;
                case 'applications':
                  _navigateToLoanApplications();
                  break;
                case 'settings':
                  _navigateToSystemSettings();
                  break;
                case 'wallet':
                  _navigateToAdminWallet();
                  break;
                case 'logout':
                  _logout();
                  break;
              }
            },
            itemBuilder: (context) => [
              // User info in dropdown
              if (authState.user != null)
                PopupMenuItem(
                  enabled: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${authState.user!.firstName} ${authState.user!.lastName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        authState.user!.email,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      Text(
                        'Role: ${authState.user!.role}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const Divider(),
                    ],
                  ),
                ),
              // NOTIFICATIONS IN DROPDOWN
              PopupMenuItem(
                value: 'notifications',
                child: Row(
                  children: [
                    Stack(
                      children: [
                        const Icon(Icons.notifications, size: 20, color: Colors.green),
                        if (notificationState.unreadCount > 0)
                          Positioned(
                            right: 0,
                            top: 0,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    const Text('Notifications'),
                    if (notificationState.unreadCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(
                          '(${notificationState.unreadCount})',
                          style: const TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'users',
                child: Row(
                  children: [
                    Icon(Icons.people, size: 20, color: Colors.green),
                    SizedBox(width: 8),
                    Text('User Management'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'applications',
                child: Row(
                  children: [
                    Icon(Icons.description, size: 20, color: Colors.green),
                    SizedBox(width: 8),
                    Text('Loan Applications'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings, size: 20,color: Colors.green),
                    SizedBox(width: 8),
                    Text('System Settings'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'wallet',
                child: Row(
                  children: [
                    Icon(Icons.account_balance_wallet, size: 20, color:Colors.green),
                    SizedBox(width: 8),
                    Text('Admin Wallet'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 20, color: Colors.red),
                    const SizedBox(width: 8),
                    Text(
                      'Logout',
                      style: TextStyle(color: Colors.red),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: adminState.isLoading && adminState.stats == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                await ref.read(adminProvider.notifier).refreshAllData();
                await ref.read(notificationsProvider.notifier).refreshNotifications();
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Admin Panel',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryColor,
                                ),
                          ),
                          const SizedBox(height: 8),
                          // Text(
                          //   'Loan management',
                          //   style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          //         color: Colors.grey.shade600,
                          //       ),
                          // ),
                          // NOTIFICATION QUICK VIEW
                          if (notificationState.unreadCount > 0) ...[
                            const SizedBox(height: 12),
                            GestureDetector(
                              onTap: _navigateToNotifications,
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.blue.shade200),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.notifications_active, color: Colors.blue.shade600),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${notificationState.unreadCount} unread notification${notificationState.unreadCount == 1 ? '' : 's'}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.blue.shade800,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Tap to view notifications',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.blue.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(Icons.arrow_forward_ios, size: 16, color: Colors.blue.shade600),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          // Quick admin wallet button in header
                          if (authState.user != null) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(Icons.person, size: 16, color: Colors.grey.shade600),
                                const SizedBox(width: 8),
                                Text(
                                  '${authState.user!.firstName} ${authState.user!.lastName}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const Spacer(),
                                OutlinedButton(
                                  onPressed: _navigateToAdminWallet,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.primaryColor,
                                    side: BorderSide(color: AppTheme.primaryColor),
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.account_balance_wallet, size: 16),
                                      SizedBox(width: 4),
                                      Text('Admin Wallet'),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),
                  _buildSystemHealthCard(adminState),
                  const SizedBox(height: 20),

                  Text(
                    'Platform Overview',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),

                  if (adminState.stats != null)
                    _buildStatsGrid(adminState.stats!),

                  const SizedBox(height: 24),

                  Text(
                    'Quick Actions',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),

                  _buildQuickActions(),

                  const SizedBox(height: 24),

                  _buildPortfolioCard(adminState),
                  const SizedBox(height: 20),

                  _buildRecentActivityCard(adminState),
                  
                  // NOTIFICATIONS PREVIEW (Optional - shows latest notifications)
                  const SizedBox(height: 20),
                  _buildNotificationsPreview(notificationState),
                ],
              ),
            ),
    );
  }

  // Add this new method for notifications preview
  Widget _buildNotificationsPreview(NotificationsState notificationState) {
    // Use the existing notifications list instead of latestNotifications getter
    final recentNotifications = notificationState.notifications.take(5).toList();
    
    if (recentNotifications.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Notifications',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                TextButton(
                  onPressed: _navigateToNotifications,
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...recentNotifications.take(3).map((notification) => ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: notification.typeColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  notification.typeIcon,
                  color: notification.typeColor,
                  size: 16,
                ),
              ),
              title: Text(
                notification.title,
                style: TextStyle(
                  fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold,
                ),
              ),
              subtitle: Text(
                notification.message,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: notification.isRead
                  ? null
                  : Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor,
                        shape: BoxShape.circle,
                      ),
                    ),
              onTap: () {
                if (!notification.isRead) {
                  ref.read(notificationsProvider.notifier).markAsRead(notification.id);
                }
                _navigateToNotifications();
              },
            )).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSystemHealthCard(AdminState adminState) {
    final systemHealth = adminState.systemHealth;
    
    if (systemHealth == null) {
      return Card(
        color: Colors.grey.withOpacity(0.1),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.help, color: Colors.grey, size: 40),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'System Status: Loading...',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text('Gathering system information...'),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      color: systemHealth.statusColor.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              systemHealth.isHealthy ? Icons.check_circle : Icons.warning,
              color: systemHealth.statusColor,
              size: 40,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'System Status: ${systemHealth.displayStatus}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: systemHealth.statusColor,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Last checked: ${_formatTime(systemHealth.lastChecked)}'),
                  Text('CPU: ${systemHealth.cpuUsage.toStringAsFixed(1)}% | Memory: ${systemHealth.memoryUsage.toStringAsFixed(1)}%'),
                  
                  // Show real connection information
                  if (systemHealth.connectionDetails != null) ...[
                    Row(
                      children: [
                        Icon(Icons.link, size: 12, color: systemHealth.connectionStatusColor),
                        const SizedBox(width: 4),
                        Text(
                          'DB Connections: ${systemHealth.connectionDisplay}',
                          style: TextStyle(
                            color: systemHealth.connectionStatusColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Text('Active connections: ${systemHealth.activeConnections}'),
                  ],
                  
                  Text('Database: ${systemHealth.databaseStatus} | API: ${systemHealth.apiStatus}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  

  Widget _buildStatsGrid(AdminStats stats) {
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.2,
      ),
      children: [
        _buildStatCard(
          'Total Users',
          '${stats.totalUsers}',
          Icons.people,
          Colors.blue,
        ),
        _buildStatCard(
          'Active Loans',
          '${stats.activeLoans}',
          Icons.credit_card,
          Colors.green,
        ),
        _buildStatCard(
          'Pending Applications',
          '${stats.pendingApplications}',
          Icons.pending_actions,
          Colors.orange,
        ),
        _buildStatCard(
          'Total Portfolio',
          'KSh ${stats.totalLoanAmount.toStringAsFixed(0)}',
          Icons.account_balance_wallet,
          Colors.purple,
        ),
        _buildStatCard(
          'Repayment Rate',
          '${stats.repaymentRate.toStringAsFixed(1)}%',
          Icons.trending_up,
          Colors.teal,
        ),
        _buildStatCard(
          'Overdue Loans',
          '${stats.overdueLoans}',
          Icons.warning,
          Colors.red,
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.5,
      ),
      children: [
        _buildActionCard(
          'User Management',
          Icons.people,
          Colors.blue,
          _navigateToUserManagement,
        ),
        _buildActionCard(
          'Loan Applications',
          Icons.description,
          Colors.orange,
          _navigateToLoanApplications,
        ),
        _buildActionCard(
          'System Settings',
          Icons.settings,
          Colors.green,
          _navigateToSystemSettings,
        ),
        _buildActionCard(
          'Admin Wallet',
          Icons.account_balance_wallet,
          AppTheme.primaryColor,
          _navigateToAdminWallet,
        ),
      ],
    );
  }

  Widget _buildActionCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPortfolioCard(AdminState adminState) {
    final portfolio = adminState.loanPortfolio;
    
    if (portfolio == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Loan Portfolio Summary',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              const Center(child: CircularProgressIndicator()),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Loan Portfolio Summary',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            
            // Portfolio values
            _buildPortfolioItem('Total Portfolio Value', 'KSh ${portfolio.totalPortfolioValue.toStringAsFixed(0)}'),
            _buildPortfolioItem('Active Loans Value', 'KSh ${portfolio.activeLoansValue.toStringAsFixed(0)}'),
            _buildPortfolioItem('Repaid Loans Value', 'KSh ${portfolio.repaidLoansValue.toStringAsFixed(0)}'),
            _buildPortfolioItem('Defaulted Loans Value', 'KSh ${portfolio.defaultedLoansValue.toStringAsFixed(0)}'),
            
            const SizedBox(height: 8),
            
            // Performance metrics
            Row(
              children: [
                _buildPortfolioMetric('Repayment Rate', '${portfolio.repaymentRate.toStringAsFixed(1)}%'),
                const SizedBox(width: 16),
                _buildPortfolioMetric('Default Rate', '${portfolio.defaultRate.toStringAsFixed(1)}%'),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // Additional metrics
            Row(
              children: [
                _buildPortfolioMetric('Approval Rate', '${portfolio.performance.approvalRate.toStringAsFixed(1)}%'),
                const SizedBox(width: 16),
                _buildPortfolioMetric('Avg Loan Size', 'KSh ${portfolio.performance.averageLoanSize.toStringAsFixed(0)}'),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // Summary counts
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _buildSummaryChip('Total Loans: ${portfolio.summary.totalLoans}'),
                _buildSummaryChip('Active: ${portfolio.summary.activeLoans}'),
                _buildSummaryChip('Paid: ${portfolio.summary.paidLoans}'),
                _buildSummaryChip('Defaulted: ${portfolio.summary.defaultedLoans}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildPortfolioItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildPortfolioMetric(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivityCard(AdminState adminState) {
    final activities = adminState.recentActivities;
    
    if (activities.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recent Activity',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text('No recent activity'),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Activity',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                TextButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Full activity log coming soon')),
                    );
                  },
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...activities.take(3).map((activity) => ListTile(
              leading: Icon(activity.icon, color: activity.iconColor),
              title: Text(activity.description),
              subtitle: Text('${activity.userName} • ${_formatTime(activity.timestamp)}'),
              trailing: Text(
                _getTimeAgo(activity.timestamp),
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            )).toList(),
          ],
        ),
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}