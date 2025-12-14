import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/empty_state.dart';
import 'package:loan_app/core/widgets/error_state.dart';
import 'package:loan_app/features/repayments/presentation/providers/repayment_provider.dart';
import 'package:loan_app/features/repayments/data/models/repayment_models.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String _selectedFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(repaymentProvider.notifier).loadTransactions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final repaymentState = ref.watch(repaymentProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction History'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          // Filter button
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() {
                _selectedFilter = value;
              });
              ref.read(repaymentProvider.notifier).loadTransactions(status: value == 'ALL' ? null : value);
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'ALL', child: Text('All Transactions')),
              const PopupMenuItem(value: 'COMPLETED', child: Text('Completed')),
              const PopupMenuItem(value: 'PENDING', child: Text('Pending')),
              const PopupMenuItem(value: 'FAILED', child: Text('Failed')),
            ],
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  const Icon(Icons.filter_list),
                  const SizedBox(width: 4),
                  Text(_getFilterText(_selectedFilter)),
                ],
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(repaymentProvider.notifier).refreshTransactions(),
        child: _buildTransactionsList(repaymentState),
      ),
    );
  }

  Widget _buildTransactionsList(RepaymentState state) {
    if (state.isLoading && state.transactions.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null && state.transactions.isEmpty) {
      return ErrorState(
        title: 'Unable to load transactions',
        description: state.error!,
        buttonText: 'Try Again',
        onRetry: () => ref.read(repaymentProvider.notifier).refreshTransactions(),
      );
    }

    if (state.transactions.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long,
        title: 'No transactions found',
        description: 'Your transaction history will appear here',
        buttonText: 'Make a Payment',
        onButtonPressed: () {
          context.go('/my-loans');
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: state.transactions.length,
      itemBuilder: (context, index) {
        final transaction = state.transactions[index];
        return _buildTransactionCard(context, transaction);
      },
    );
  }

  Widget _buildTransactionCard(BuildContext context, Transaction transaction) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with amount and status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  transaction.formattedAmount,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: transaction.statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: transaction.statusColor),
                  ),
                  child: Text(
                    transaction.statusDisplay,
                    style: TextStyle(
                      color: transaction.statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Transaction details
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
              ),
            ),

            const SizedBox(height: 8),

            // M-Pesa code and date
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (transaction.mpesaCode != null)
                  Text(
                    'M-Pesa: ${transaction.mpesaCode}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                Text(
                  transaction.formattedDate,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _getFilterText(String filter) {
    switch (filter) {
      case 'ALL':
        return 'All';
      case 'COMPLETED':
        return 'Completed';
      case 'PENDING':
        return 'Pending';
      case 'FAILED':
        return 'Failed';
      default:
        return 'Filter';
    }
  }
}