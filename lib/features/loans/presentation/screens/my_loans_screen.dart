import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/loans/presentation/providers/loans_provider.dart';
import 'package:loan_app/features/loans/data/models/loan_models.dart';

class MyLoansScreen extends ConsumerStatefulWidget {
  const MyLoansScreen({super.key});

  @override
  ConsumerState<MyLoansScreen> createState() => _MyLoansScreenState();
}

class _MyLoansScreenState extends ConsumerState<MyLoansScreen> {
  @override
  void initState() {
    super.initState();
    // Load active loans when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(loansProvider.notifier).loadActiveLoans();
    });
  }

  void _showPaymentOptions(BuildContext context) {
    final loansState = ref.read(loansProvider);
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return PaymentOptionsBottomSheet(
          loans: loansState.activeLoans,
          totalOutstanding: loansState.totalOutstanding,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final loansState = ref.watch(loansProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Loans'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(loansProvider.notifier).refreshActiveLoans(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary Card
              if (loansState.activeLoans.isNotEmpty)
                Card(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total Outstanding',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              'KSh ${loansState.totalOutstanding.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Monthly Payment'),
                            Text(
                              'KSh ${loansState.totalMonthlyPayment.toStringAsFixed(0)}',
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Active Loans'),
                            Text(
                              loansState.totalActiveLoans.toString(),
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 16),

              // Loading State
              if (loansState.isLoading && loansState.activeLoans.isEmpty)
                const Center(child: CircularProgressIndicator()),

              // Error State
              if (loansState.error != null && loansState.activeLoans.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade600),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          loansState.error!,
                          style: TextStyle(color: Colors.red.shade800),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.refresh, color: Colors.red.shade600),
                        onPressed: () => ref.read(loansProvider.notifier).loadActiveLoans(),
                      ),
                    ],
                  ),
                ),

              // Empty State
              if (!loansState.isLoading && loansState.activeLoans.isEmpty && loansState.error == null)
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.credit_card, size: 64, color: Colors.grey.shade400),
                      const SizedBox(height: 16),
                      const Text(
                        'No Active Loans',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'You don\'t have any active loans at the moment',
                        style: TextStyle(color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      PrimaryButton(
                        text: 'Apply for Loan',
                        onPressed: () {
                          context.push('/apply-loan');
                        },
                      ),
                    ],
                  ),
                ),

              // Loans List
              if (loansState.activeLoans.isNotEmpty) ...[
                Text(
                  'Active Loans (${loansState.activeLoans.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 16),
                ...loansState.activeLoans.map((loan) => _buildLoanCard(context, loan)).toList(),
              ],

              const SizedBox(height: 32),

              // Action Buttons
              if (loansState.activeLoans.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PrimaryButton(
                      text: 'Make Payment',
                      onPressed: () {
                        _showPaymentOptions(context);
                      },
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () {
                        context.push('/bulk-payment');
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryColor,
                        side: BorderSide(color: AppTheme.primaryColor),
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      child: const Text('Bulk Payment'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        context.push('/transactions');
                      },
                      child: const Text('View All Transactions'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoanCard(BuildContext context, Loan loan) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with amount and status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  loan.formattedPrincipal,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: loan.statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: loan.statusColor),
                  ),
                  child: Text(
                    loan.statusDisplay,
                    style: TextStyle(
                      color: loan.statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Progress Bar
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Paid: ${loan.formattedPaid}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      'Total: ${loan.formattedTotal}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: loan.progress,
                  backgroundColor: Colors.grey.shade300,
                  valueColor: AlwaysStoppedAnimation<Color>(loan.statusColor),
                ),
                const SizedBox(height: 4),
                Text(
                  '${(loan.progress * 100).toStringAsFixed(1)}% paid',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Due Date and Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Due Date',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    Text(
                      loan.formattedDueDate,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      loan.dueStatus,
                      style: TextStyle(
                        fontSize: 12,
                        color: loan.dueStatusColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        _makeSingleLoanPayment(context, loan);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryColor,
                        side: BorderSide(color: AppTheme.primaryColor),
                      ),
                      child: const Text('Pay'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        ref.read(loansProvider.notifier).loadLoanDetails(loan.id);
                        context.push('/loan-details', extra: loan.id);
                      },
                      style: ElevatedButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: AppTheme.primaryColor,
                      ),
                      child: const Text('Details'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _makeSingleLoanPayment(BuildContext context, Loan loan) {
    context.push('/repayment', extra: loan);
  }
}

// Payment Options Bottom Sheet Widget
class PaymentOptionsBottomSheet extends StatelessWidget {
  final List<Loan> loans;
  final double totalOutstanding;

  const PaymentOptionsBottomSheet({
    super.key,
    required this.loans,
    required this.totalOutstanding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Icon(Icons.payments, size: 48, color: AppTheme.primaryColor),
          ),
          const SizedBox(height: 16),
          const Text(
            'Payment Options',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Total Outstanding: KSh ${totalOutstanding.toStringAsFixed(0)}',
            style: const TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          // Option 1: Pay All Loans
          _buildPaymentOption(
            context,
            icon: Icons.payment,
            title: 'Pay All Loans',
            subtitle: 'Make a single payment for all active loans',
            amount: totalOutstanding,
            onTap: () {
              Navigator.of(context).pop();
              context.push('/bulk-payment');
            },
          ),

          const SizedBox(height: 16),

          // Option 2: Pay Individual Loan
          _buildPaymentOption(
            context,
            icon: Icons.credit_card,
            title: 'Pay Individual Loan',
            subtitle: 'Select a specific loan to pay',
            onTap: () {
              Navigator.of(context).pop();
              _showLoanSelection(context);
            },
          ),

          const SizedBox(height: 16),

          // Option 3: Custom Amount
          _buildPaymentOption(
            context,
            icon: Icons.edit,
            title: 'Custom Amount',
            subtitle: 'Pay any amount towards your loans',
            onTap: () {
              Navigator.of(context).pop();
              _showCustomAmountDialog(context);
            },
          ),

          const SizedBox(height: 24),

          // Cancel Button
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.grey,
              side: const BorderSide(color: Colors.grey),
              minimumSize: const Size(double.infinity, 50),
            ),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    double? amount,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      child: ListTile(
        leading: Icon(icon, color: AppTheme.primaryColor, size: 32),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(subtitle),
        trailing: amount != null
            ? Text(
                'KSh ${amount.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              )
            : const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }

  void _showLoanSelection(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Select Loan to Pay',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: loans.length,
                  itemBuilder: (context, index) {
                    final loan = loans[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Icon(
                          Icons.credit_card,
                          color: AppTheme.primaryColor,
                        ),
                        title: Text(loan.formattedPrincipal),
                        subtitle: Text('Due: ${loan.formattedDueDate}'),
                        trailing: Text(
                          loan.formattedRemaining,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        onTap: () {
                          Navigator.of(context).pop();
                          context.push('/repayment', extra: loan);
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.grey,
                  side: const BorderSide(color: Colors.grey),
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCustomAmountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Custom Payment'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('This feature allows you to pay any amount towards your loans.'),
              SizedBox(height: 16),
              Text('The amount will be distributed across your active loans based on their outstanding balances.'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.push('/bulk-payment');
              },
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );
  }
}