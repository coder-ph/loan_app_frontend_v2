import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/loans_advanced/presentation/providers/provider_provider.dart';
import 'package:loan_app/features/loans_advanced/data/models/provider_models.dart';

class ProviderDashboardScreen extends ConsumerStatefulWidget {
  const ProviderDashboardScreen({super.key});

  @override
  ConsumerState<ProviderDashboardScreen> createState() => _ProviderDashboardScreenState();
}

class _ProviderDashboardScreenState extends ConsumerState<ProviderDashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Load provider data when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(providerProvider.notifier).refreshAllData();
    });
  }

  void _navigateToApplications() {
    context.push('/provider/applications');
  }

  void _navigateToCommissions() {
    context.push('/provider/commissions');
  }

  void _navigateToSettings() {
    context.push('/provider/settings');
  }

  void _navigateToBatchDisbursement() {
    context.push('/provider/batch-disbursement');
  }

  void _navigateToDisbursementHistory() {
    context.push('/provider/disbursement-history');
  }

  void _navigateToFinancialReports() {
    context.push('/provider/financial-reports');
  }

  void _navigateToCustomReports() {
    context.push('/provider/custom-reports');
  }

  void _navigateToAnalytics() {
    context.push('/analytics');
  }

  void _refreshData() {
    ref.read(providerProvider.notifier).refreshAllData();
  }

  @override
  Widget build(BuildContext context) {
    final providerState = ref.watch(providerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Provider Dashboard'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshData,
            tooltip: 'Refresh Data',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'applications':
                  _navigateToApplications();
                  break;
                case 'commissions':
                  _navigateToCommissions();
                  break;
                case 'settings':
                  _navigateToSettings();
                  break;
                case 'analytics':
                  _navigateToAnalytics();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'applications',
                child: Row(
                  children: [
                    Icon(Icons.description, size: 20),
                    SizedBox(width: 8),
                    Text('Loan Applications'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'commissions',
                child: Row(
                  children: [
                    Icon(Icons.attach_money, size: 20),
                    SizedBox(width: 8),
                    Text('Commissions'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'analytics',
                child: Row(
                  children: [
                    Icon(Icons.analytics, size: 20),
                    SizedBox(width: 8),
                    Text('Performance Analytics'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings, size: 20),
                    SizedBox(width: 8),
                    Text('Provider Settings'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: providerState.isLoading && providerState.stats == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => ref.read(providerProvider.notifier).refreshAllData(),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Welcome Card
                  Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Loan Provider Dashboard',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryColor,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Manage loan applications and track your performance',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.grey.shade600,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Commission Overview
                  if (providerState.stats != null) ...[
                    _buildCommissionCard(providerState.stats!),
                    const SizedBox(height: 20),
                  ],

                  // Quick Stats Grid
                  Text(
                    'Performance Overview',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),

                  if (providerState.stats != null)
                    _buildStatsGrid(providerState.stats!),

                  const SizedBox(height: 24),

                  // Quick Actions
                  Text(
                    'Quick Actions',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),

                  _buildQuickActions(),

                  const SizedBox(height: 24),

                  // Performance Metrics
                  if (providerState.performance != null) ...[
                    _buildPerformanceCard(providerState.performance!),
                    const SizedBox(height: 20),
                  ],

                  // Recent Commissions
                  if (providerState.commissions.isNotEmpty) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Recent Commissions',
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                                TextButton(
                                  onPressed: _navigateToCommissions,
                                  child: const Text('View All'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ...providerState.commissions.take(3).map((commission) => 
                              _buildCommissionItem(commission)
                            ).toList(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildCommissionCard(ProviderStats stats) {
    return Card(
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.attach_money,
              color: Colors.green.shade600,
              size: 40,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Commission Earned',
                    style: TextStyle(
                      color: Colors.green.shade800,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'KSh ${stats.totalCommission.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'This Month: KSh ${stats.monthlyCommission.toStringAsFixed(0)}',
                    style: TextStyle(
                      color: Colors.green.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsGrid(ProviderStats stats) {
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
          'Pending Applications',
          '${stats.pendingApplications}',
          Icons.pending_actions,
          Colors.orange,
        ),
        _buildStatCard(
          'Approval Rate',
          '${stats.approvalRate.toStringAsFixed(1)}%',
          Icons.check_circle,
          Colors.green,
        ),
        _buildStatCard(
          'Active Loans',
          '${stats.activeLoans}',
          Icons.credit_card,
          Colors.blue,
        ),
        _buildStatCard(
          'Portfolio Value',
          'KSh ${stats.portfolioValue.toStringAsFixed(0)}',
          Icons.account_balance_wallet,
          Colors.purple,
        ),
        _buildStatCard(
          'Default Rate',
          '${stats.defaultRate.toStringAsFixed(1)}%',
          Icons.warning,
          Colors.red,
        ),
        _buildStatCard(
          'Total Processed',
          '${stats.totalApplications}',
          Icons.description,
          Colors.teal,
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
          'Review Applications',
          Icons.description,
          Colors.blue,
          _navigateToApplications,
        ),
        _buildActionCard(
          'Financial Reports',
          Icons.bar_chart,
          Colors.purple,
          _navigateToFinancialReports,
        ),
        _buildActionCard(
          'Custom Reports',
          Icons.description,
          Colors.teal,
          _navigateToCustomReports,
        ),
        _buildActionCard(
          'Commission Report',
          Icons.attach_money,
          Colors.green,
          _navigateToCommissions,
        ),
        _buildActionCard(
          'Provider Settings',
          Icons.settings,
          Colors.orange,
          _navigateToSettings,
        ),
        _buildActionCard(
          'Performance Analytics',
          Icons.analytics,
          Colors.purple,
          _navigateToAnalytics,
        ),
        _buildActionCard(
          'Batch Disbursement',
          Icons.playlist_add_check,
          Colors.green,
          _navigateToBatchDisbursement,
        ),
        _buildActionCard(
          'Disbursement History',
          Icons.history,
          Colors.blue,
          _navigateToDisbursementHistory,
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

  Widget _buildPerformanceCard(ProviderPerformance performance) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Performance Metrics',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildPerformanceMetric('Monthly Commission', 'KSh ${performance.monthlyCommission.toStringAsFixed(0)}'),
                const SizedBox(width: 16),
                _buildPerformanceMetric('Quarterly Commission', 'KSh ${performance.quarterlyCommission.toStringAsFixed(0)}'),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildPerformanceMetric('Average Loan Size', 'KSh ${performance.averageLoanSize.toStringAsFixed(0)}'),
                const SizedBox(width: 16),
                _buildPerformanceMetric('Applications Processed', '${performance.totalApplicationsProcessed}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceMetric(String label, String value) {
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

  Widget _buildCommissionItem(CommissionRecord commission) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: commission.statusColor.withOpacity(0.2),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.attach_money,
          color: commission.statusColor,
          size: 20,
        ),
      ),
      title: Text(commission.typeDisplay),
      subtitle: Text('Earned: ${commission.formattedDate}'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            commission.formattedAmount,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: commission.statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              commission.status,
              style: TextStyle(
                color: commission.statusColor,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}