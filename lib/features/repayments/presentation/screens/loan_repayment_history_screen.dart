import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/empty_state.dart';
import 'package:loan_app/core/widgets/error_state.dart';
import 'package:loan_app/core/widgets/loading_screen.dart';
import 'package:loan_app/features/repayments/presentation/providers/repayment_provider.dart';
import 'package:loan_app/features/repayments/data/models/repayment_models.dart';

class LoanRepaymentHistoryScreen extends ConsumerStatefulWidget {
  final String loanId;

  const LoanRepaymentHistoryScreen({super.key, required this.loanId});

  @override
  ConsumerState<LoanRepaymentHistoryScreen> createState() => _LoanRepaymentHistoryScreenState();
}

class _LoanRepaymentHistoryScreenState extends ConsumerState<LoanRepaymentHistoryScreen> {
  @override
  void initState() {
    super.initState();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(repaymentProvider.notifier).loadLoanTransactions(widget.loanId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final repaymentState = ref.watch(repaymentProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Repayment History'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(repaymentProvider.notifier).refreshLoanTransactions(widget.loanId),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(repaymentProvider.notifier).refreshLoanTransactions(widget.loanId),
        child: _buildRepaymentHistoryList(repaymentState),
      ),
    );
  }

  Widget _buildRepaymentHistoryList(RepaymentState state) {
    if (state.isLoading && state.loanTransactions.isEmpty) {
      return const LoadingScreen(message: 'Loading repayment history...');
    }

    if (state.error != null && state.loanTransactions.isEmpty) {
      return ErrorState(
        title: 'Unable to load repayment history',
        description: state.error!,
        buttonText: 'Try Again',
        onRetry: () => ref.read(repaymentProvider.notifier).refreshLoanTransactions(widget.loanId),
      );
    }

    if (state.loanTransactions.isEmpty) {
      return EmptyState(
        icon: Icons.payments,
        title: 'No Repayments Found',
        description: 'No repayment history found for this loan. All repayments will appear here.',
        buttonText: 'Make Payment',
        onButtonPressed: () {
          // Navigate back and show payment option
          context.pop();
          // You might want to trigger payment flow here
        },
      );
    }

    // Calculate summary statistics
    final totalPaid = state.loanTransactions
        .where((t) => t.status == 'COMPLETED')
        .map((t) => t.amount)
        .fold(0.0, (sum, amount) => sum + amount);

    final completedPayments = state.loanTransactions
        .where((t) => t.status == 'COMPLETED')
        .length;

    final failedPayments = state.loanTransactions
        .where((t) => t.status == 'FAILED')
        .length;

    return Column(
      children: [
        // Summary Card
        Card(
          margin: const EdgeInsets.all(16),
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildSummaryItem('Total Paid', 'KSh ${totalPaid.toStringAsFixed(0)}', Icons.attach_money),
                    _buildSummaryItem('Successful', '$completedPayments', Icons.check_circle),
                    _buildSummaryItem('Failed', '$failedPayments', Icons.error_outline),
                  ],
                ),
                const SizedBox(height: 8),
                Divider(color: Colors.grey.shade300),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildSummaryItem('Total', '${state.loanTransactions.length}', Icons.list),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Transactions List Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                'Transaction History',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                '${state.loanTransactions.length} items',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // Transactions List
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: state.loanTransactions.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final transaction = state.loanTransactions[index];
              return _buildRepaymentCard(context, transaction);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primaryColor, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        const SizedBox(height: 4),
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

  Widget _buildRepaymentCard(BuildContext context, Transaction transaction) {
    return Card(
      elevation: 1,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with amount and status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    transaction.formattedAmount,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: transaction.statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: transaction.statusColor, width: 1),
                  ),
                  child: Text(
                    transaction.statusDisplay,
                    style: TextStyle(
                      color: transaction.statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Transaction details in two columns
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left column - Type and description
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.typeDisplay,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        transaction.description,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 16),

                // Right column - Date and M-Pesa code
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      transaction.formattedDate,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (transaction.mpesaCode != null) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'M-Pesa: ${transaction.mpesaCode}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.blue,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),

            // Additional status information
            if (transaction.status == 'FAILED') ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red.shade600, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Payment failed. Please try again.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.red.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (transaction.status == 'PENDING') ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule, color: Colors.orange.shade600, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Payment processing...',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}