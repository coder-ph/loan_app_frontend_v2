import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart'; // Add this import
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/empty_state.dart';
import 'package:loan_app/core/widgets/error_state.dart';
import 'package:loan_app/features/analytics/presentation/providers/analytics_provider.dart';
import 'package:loan_app/features/analytics/data/models/analytics_models.dart';

class AnalyticsDashboard extends ConsumerStatefulWidget {
  const AnalyticsDashboard({super.key});

  @override
  ConsumerState<AnalyticsDashboard> createState() => _AnalyticsDashboardState();
}

class _AnalyticsDashboardState extends ConsumerState<AnalyticsDashboard> {
  @override
  void initState() {
    super.initState();
    // Load analytics when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(analyticsProvider.notifier).loadAnalytics();
    });
  }

  void _navigateToApplyLoan() {
    context.push('/apply-loan');
  }

  @override
  Widget build(BuildContext context) {
    final analyticsState = ref.watch(analyticsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Financial Analytics'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(analyticsProvider.notifier).refreshAnalytics(),
        child: _buildAnalyticsContent(analyticsState),
      ),
    );
  }

  Widget _buildAnalyticsContent(AnalyticsState state) {
    if (state.isLoading && state.financialSummary == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null && state.financialSummary == null) {
      return ErrorState(
        title: 'Unable to load analytics',
        description: state.error!,
        buttonText: 'Try Again',
        onRetry: () => ref.read(analyticsProvider.notifier).refreshAnalytics(),
      );
    }

    if (state.financialSummary == null) {
      return EmptyState(
        icon: Icons.analytics,
        title: 'No Analytics Data',
        description: 'Your financial analytics will appear here once you have loan activity',
        buttonText: 'Apply for Loan',
        onButtonPressed: _navigateToApplyLoan, // Updated this line
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Financial Summary Cards
          _buildFinancialSummary(state.financialSummary!),
          
          const SizedBox(height: 24),
          
          // Financial Insights
          _buildFinancialInsights(state.insights),
          
          const SizedBox(height: 24),
          
          // Payment Schedule
          _buildPaymentSchedule(state.paymentSchedule),
          
          const SizedBox(height: 24),
          
          // Monthly Trends
          _buildMonthlyTrends(state.monthlyData),
        ],
      ),
    );
  }

  Widget _buildFinancialSummary(FinancialSummary summary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Financial Summary',
          style: TextStyle(
            fontSize: 20,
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
          children: [
            _buildSummaryCard(
              'Total Borrowed',
              'KSh ${summary.totalBorrowed.toStringAsFixed(0)}',
              Icons.trending_up,
              Colors.blue,
            ),
            _buildSummaryCard(
              'Total Repaid',
              'KSh ${summary.totalRepaid.toStringAsFixed(0)}',
              Icons.payments,
              Colors.green,
            ),
            _buildSummaryCard(
              'Outstanding',
              'KSh ${summary.outstandingBalance.toStringAsFixed(0)}',
              Icons.account_balance_wallet,
              Colors.orange,
            ),
            _buildSummaryCard(
              'Progress',
              '${(summary.repaymentProgress * 100).toStringAsFixed(0)}%',
              Icons.bar_chart,
              AppTheme.primaryColor,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinancialInsights(List<FinancialInsight> insights) {
    if (insights.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Financial Insights',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ...insights.map((insight) => _buildInsightCard(insight)).toList(),
      ],
    );
  }

  Widget _buildInsightCard(FinancialInsight insight) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: insight.typeColor.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(insight.typeIcon, color: insight.typeColor, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    insight.title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: insight.typeColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    insight.description,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentSchedule(List<PaymentSchedule> schedule) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payment Schedule',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ...schedule.map((payment) => _buildPaymentScheduleItem(payment)).toList(),
      ],
    );
  }

  Widget _buildPaymentScheduleItem(PaymentSchedule payment) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 40,
              decoration: BoxDecoration(
                color: payment.statusColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    payment.formattedDate,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(payment.formattedAmount),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: payment.statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: payment.statusColor),
              ),
              child: Text(
                payment.statusDisplay,
                style: TextStyle(
                  color: payment.statusColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyTrends(List<MonthlyData> monthlyData) {
    final borrowedData = monthlyData.where((d) => d.type == 'borrowed').toList();
    final repaidData = monthlyData.where((d) => d.type == 'repaid').toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Monthly Trends',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildTrendRow('Borrowed', borrowedData),
                const SizedBox(height: 16),
                _buildTrendRow('Repaid', repaidData),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTrendRow(String title, List<MonthlyData> data) {
    final maxAmount = data.isNotEmpty 
        ? data.map((d) => d.amount).reduce((a, b) => a > b ? a : b)
        : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: data.map((monthData) {
            final percentage = maxAmount > 0 ? monthData.amount / maxAmount : 0;
            return Column(
              children: [
                Container(
                  width: 30,
                  height: (100 * percentage).toDouble(), 
                  decoration: BoxDecoration(
                    color: title == 'Borrowed' ? Colors.blue : Colors.green,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 4),
                Text(monthData.month),
                Text(
                  'KSh ${monthData.amount.toStringAsFixed(0)}',
                  style: const TextStyle(fontSize: 10),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}