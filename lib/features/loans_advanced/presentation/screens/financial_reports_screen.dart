import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/loans_advanced/presentation/providers/reporting_provider.dart';
import 'package:loan_app/features/loans_advanced/data/models/reporting_models.dart';
import 'package:loan_app/features/loans_advanced/data/models/provider_models.dart';

class FinancialReportsScreen extends ConsumerStatefulWidget {
  const FinancialReportsScreen({super.key});

  @override
  ConsumerState<FinancialReportsScreen> createState() => _FinancialReportsScreenState();
}

class _FinancialReportsScreenState extends ConsumerState<FinancialReportsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(reportingProvider.notifier).refreshAllData();
    });
  }

  void _refreshData() {
    ref.read(reportingProvider.notifier).refreshAllData();
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (context) => ExportReportDialog(
        onExport: (request) => _handleExport(request),
      ),
    );
  }

  Future<void> _handleExport(ExportRequest request) async {
    final success = await ref.read(reportingProvider.notifier).exportReport(request);
    
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${request.format.toUpperCase()} report exported successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } else if (mounted) {
      final error = ref.read(reportingProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'Failed to export report'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _quickExportToCsv() async {
    final reportingState = ref.read(reportingProvider);
    final transactions = reportingState.transactions;
    
    if (transactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No transactions available to export'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final success = await ref.read(reportingProvider.notifier).exportToCsv(
      transactions,
      'financial_report_${DateTime.now().millisecondsSinceEpoch}',
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('CSV report exported successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final reportingState = ref.watch(reportingProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Financial Reports'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshData,
            tooltip: 'Refresh',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.download),
            tooltip: 'Export Options',
            onSelected: (value) {
              if (value == 'quick_csv') {
                _quickExportToCsv();
              } else if (value == 'custom_export') {
                _showExportDialog();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'quick_csv',
                child: Row(
                  children: [
                    Icon(Icons.table_chart, size: 20),
                    SizedBox(width: 8),
                    Text('Quick CSV Export'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'custom_export',
                child: Row(
                  children: [
                    Icon(Icons.settings, size: 20),
                    SizedBox(width: 8),
                    Text('Custom Export...'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: reportingState.isLoading && reportingState.financialSummary == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => ref.read(reportingProvider.notifier).refreshAllData(),
              child: Stack(
                children: [
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Summary Cards
                      if (reportingState.financialSummary != null)
                        _buildSummaryCards(reportingState.financialSummary!),

                      const SizedBox(height: 24),

                      // Analytics Section
                      if (reportingState.analyticsData != null)
                        _buildAnalyticsSection(reportingState.analyticsData!),

                      const SizedBox(height: 24),

                      // Quick Stats
                      if (reportingState.financialSummary != null)
                        _buildQuickStats(reportingState.financialSummary!),

                      const SizedBox(height: 24),

                      // Recent Transactions
                      _buildRecentTransactions(),

                      const SizedBox(height: 32),
                    ],
                  ),
                  
                  // Export Progress Overlay
                  if (reportingState.isExporting)
                    Container(
                      color: Colors.black54,
                      child: Center(
                        child: Card(
                          elevation: 8,
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const CircularProgressIndicator(),
                                const SizedBox(height: 16),
                                Text(
                                  reportingState.exportStatus ?? 'Exporting...',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (reportingState.exportProgress != null) ...[
                                  const SizedBox(height: 12),
                                  LinearProgressIndicator(
                                    value: reportingState.exportProgress,
                                    backgroundColor: Colors.grey.shade300,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      AppTheme.primaryColor,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${(reportingState.exportProgress! * 100).toStringAsFixed(0)}%',
                                    style: const TextStyle(fontSize: 12),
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
            ),
    );
  }

  Widget _buildSummaryCards(FinancialReportSummary summary) {
    return Column(
      children: [
        // Portfolio Overview
        Card(
          elevation: 3,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Text(
                  'Portfolio Overview',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildSummaryCard(
                      'Total Disbursed',
                      'KSh ${summary.totalDisbursed.toStringAsFixed(0)}',
                      Icons.trending_up,
                      Colors.blue,
                    ),
                    const SizedBox(width: 12),
                    _buildSummaryCard(
                      'Outstanding',
                      'KSh ${summary.outstandingBalance.toStringAsFixed(0)}',
                      Icons.account_balance_wallet,
                      Colors.orange,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildSummaryCard(
                      'Total Repaid',
                      'KSh ${summary.totalRepaid.toStringAsFixed(0)}',
                      Icons.check_circle,
                      Colors.green,
                    ),
                    const SizedBox(width: 12),
                    _buildSummaryCard(
                      'Revenue',
                      'KSh ${summary.totalRevenue.toStringAsFixed(0)}',
                      Icons.attach_money,
                      Colors.purple,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Performance Metrics
        Card(
          elevation: 3,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Text(
                  'Performance Metrics',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildMetricCard(
                      'Repayment Rate',
                      '${summary.repaymentRate.toStringAsFixed(1)}%',
                      summary.repaymentRate >= 80 ? Colors.green : Colors.orange,
                    ),
                    const SizedBox(width: 12),
                    _buildMetricCard(
                      'Default Rate',
                      '${summary.defaultRate.toStringAsFixed(1)}%',
                      summary.defaultRate <= 5 ? Colors.green : Colors.red,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildMetricCard(
                      'Portfolio Health',
                      '${summary.portfolioHealth.toStringAsFixed(1)}%',
                      summary.portfolioHealth >= 90 ? Colors.green : Colors.orange,
                    ),
                    const SizedBox(width: 12),
                    _buildMetricCard(
                      'Active Loans',
                      '${summary.activeLoans}',
                      Colors.blue,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        color: color.withOpacity(0.1),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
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
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, Color color) {
    return Expanded(
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.analytics,
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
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
      ),
    );
  }

  Widget _buildAnalyticsSection(ReportAnalyticsData analytics) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Business Analytics',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.8,
              ),
              children: [
                _buildAnalyticItem(
                  'Portfolio Value',
                  'KSh ${analytics.totalPortfolioValue.toStringAsFixed(0)}',
                  Icons.account_balance,
                  Colors.blue,
                ),
                _buildAnalyticItem(
                  'Monthly Growth',
                  '${analytics.monthlyGrowth.toStringAsFixed(1)}%',
                  Icons.trending_up,
                  analytics.monthlyGrowth >= 0 ? Colors.green : Colors.red,
                ),
                _buildAnalyticItem(
                  'Avg Loan Size',
                  'KSh ${analytics.averageLoanSize.toStringAsFixed(0)}',
                  Icons.credit_card,
                  Colors.orange,
                ),
                _buildAnalyticItem(
                  'New Customers',
                  '${analytics.newCustomersThisMonth}',
                  Icons.person_add,
                  Colors.purple,
                ),
                _buildAnalyticItem(
                  'Retention Rate',
                  '${analytics.customerRetentionRate.toStringAsFixed(1)}%',
                  Icons.people,
                  Colors.teal,
                ),
                _buildAnalyticItem(
                  'Avg Interest',
                  '${analytics.averageInterestRate.toStringAsFixed(1)}%',
                  Icons.percent,
                  Colors.red,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticItem(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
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

  Widget _buildQuickStats(FinancialReportSummary summary) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Loan Portfolio Summary',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Total Loans', '${summary.totalLoans}', Colors.blue),
                _buildStatItem('Active', '${summary.activeLoans}', Colors.green),
                _buildStatItem('Overdue', '${summary.overdueLoans}', Colors.orange),
                _buildStatItem('Completed', '${summary.completedLoans}', Colors.purple),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Center(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildRecentTransactions() {
    final reportingState = ref.watch(reportingProvider);
    final transactions = reportingState.transactions.take(5).toList();

    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recent Transactions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (transactions.isEmpty)
              const Center(
                child: Text(
                  'No recent transactions',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              ...transactions.map((transaction) => _buildTransactionItem(transaction)).toList(),
            const SizedBox(height: 16),
            if (reportingState.transactions.isNotEmpty)
              Center(
                child: TextButton(
                  onPressed: () {
                    // Navigate to full transactions screen
                  },
                  child: const Text('View All Transactions'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionItem(ReportTransaction transaction) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: transaction.typeColor.withOpacity(0.2),
          shape: BoxShape.circle,
        ),
        child: Icon(
          transaction.typeIcon,
          color: transaction.typeColor,
          size: 20,
        ),
      ),
      title: Text(transaction.typeDisplay),
      subtitle: Text(transaction.formattedDate),
      trailing: Text(
        transaction.formattedAmount,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: transaction.typeColor,
        ),
      ),
    );
  }
}

class ExportReportDialog extends ConsumerStatefulWidget {
  final Function(ExportRequest) onExport;

  const ExportReportDialog({super.key, required this.onExport});

  @override
  ConsumerState<ExportReportDialog> createState() => _ExportReportDialogState();
}

class _ExportReportDialogState extends ConsumerState<ExportReportDialog> {
  String _selectedFormat = 'CSV';
  bool _includeCharts = false;
  DateTime? _startDate;
  DateTime? _endDate;
  final List<String> _selectedColumns = [
    'date', 'type', 'amount', 'description', 'status'
  ];

  final List<String> _availableColumns = [
    'date', 'type', 'amount', 'description', 'status', 'reference', 'loanId', 'userId'
  ];

  final List<String> _formatOptions = ['CSV', 'PDF', 'EXCEL'];

  void _exportReport() {
    final request = ExportRequest(
      format: _selectedFormat,
      filter: ReportFilter(
        startDate: _startDate,
        endDate: _endDate,
      ),
      columns: _selectedColumns,
      includeCharts: _includeCharts,
    );

    widget.onExport(request);
    Navigator.of(context).pop();
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Export Financial Report'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Format Selection
            const Text('Export Format:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedFormat,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Select format',
              ),
              onChanged: (String? newValue) {
                setState(() {
                  _selectedFormat = newValue!;
                });
              },
              items: _formatOptions.map((format) {
                return DropdownMenuItem(
                  value: format,
                  child: Text(format),
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            // Date Range
            const Text('Date Range (Optional):', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _selectDate(context, true),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Start Date',
                        border: OutlineInputBorder(),
                      ),
                      child: Text(
                        _startDate != null 
                            ? '${_startDate!.day}/${_startDate!.month}/${_startDate!.year}'
                            : 'Select start date',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: () => _selectDate(context, false),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'End Date',
                        border: OutlineInputBorder(),
                      ),
                      child: Text(
                        _endDate != null 
                            ? '${_endDate!.day}/${_endDate!.month}/${_endDate!.year}'
                            : 'Select end date',
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Columns Selection
            const Text('Include Columns:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _availableColumns.map((column) {
                final isSelected = _selectedColumns.contains(column);
                return FilterChip(
                  label: Text(_formatColumnName(column)),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedColumns.add(column);
                      } else {
                        _selectedColumns.remove(column);
                      }
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            // Include Charts
            if (_selectedFormat == 'PDF') ...[
              Row(
                children: [
                  Checkbox(
                    value: _includeCharts,
                    onChanged: (value) {
                      setState(() {
                        _includeCharts = value ?? false;
                      });
                    },
                  ),
                  const Text('Include Charts and Graphs'),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        PrimaryButton(
          onPressed: _exportReport,
          text: 'Export Report',
        ),
      ],
    );
  }

  String _formatColumnName(String column) {
    switch (column) {
      case 'date': return 'Date';
      case 'type': return 'Type';
      case 'amount': return 'Amount';
      case 'description': return 'Description';
      case 'status': return 'Status';
      case 'reference': return 'Reference';
      case 'loanId': return 'Loan ID';
      case 'userId': return 'User ID';
      default: return column;
    }
  }
}