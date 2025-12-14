import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/loans/presentation/providers/loans_provider.dart';
import 'package:loan_app/features/loans/data/models/loan_models.dart';

class LoanDetailsScreen extends ConsumerStatefulWidget {
  final String loanId;

  const LoanDetailsScreen({super.key, required this.loanId});

  @override
  ConsumerState<LoanDetailsScreen> createState() => _LoanDetailsScreenState();
}

class _LoanDetailsScreenState extends ConsumerState<LoanDetailsScreen> {
  @override
  void initState() {
    super.initState();
    // Load loan details when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(loansProvider.notifier).loadLoanDetails(widget.loanId);
    });
  }

  @override
  void dispose() {
    // Clear selected loan when leaving screen
    ref.read(loansProvider.notifier).clearSelectedLoan();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loansState = ref.watch(loansProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Loan Details'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: loansState.isLoading && loansState.selectedLoan == null
          ? const Center(child: CircularProgressIndicator())
          : loansState.error != null && loansState.selectedLoan == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.grey.shade400),
                      const SizedBox(height: 16),
                      Text(
                        loansState.error!,
                        style: TextStyle(color: Colors.grey.shade600),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => ref.read(loansProvider.notifier).loadLoanDetails(widget.loanId),
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                )
              : loansState.selectedLoan == null
                  ? const Center(child: Text('Loan not found'))
                  : _buildLoanDetails(loansState),
    );
  }

  Widget _buildLoanDetails(LoansState state) {
    final loan = state.selectedLoan!;
    final metrics = state.loanMetrics;
    final breakdown = state.paymentBreakdown;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Loan Status Card
          Card(
            color: loan.statusColor.withOpacity(0.1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.credit_card,
                    color: loan.statusColor,
                    size: 32,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loan.statusDisplay,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: loan.statusColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          loan.dueStatus,
                          style: TextStyle(
                            color: loan.dueStatusColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Progress Section
          Text(
            'Repayment Progress',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Amount Paid',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      Text(
                        loan.formattedPaid,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Remaining Balance',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      Text(
                        loan.formattedRemaining,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: loan.progress,
                    backgroundColor: Colors.grey.shade300,
                    valueColor: AlwaysStoppedAnimation<Color>(loan.statusColor),
                    minHeight: 8,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${(loan.progress * 100).toStringAsFixed(1)}% Complete',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          
          Text(
            'Loan Details',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildDetailRow('Principal Amount', loan.formattedPrincipal),
                  _buildDetailRow('Interest Rate', '${(loan.interestRate * 100).toStringAsFixed(1)}%'),
                  _buildDetailRow('Total Amount', loan.formattedTotal),
                  _buildDetailRow('Due Date', loan.formattedDueDate),
                  if (loan.penaltyAmount > 0)
                    _buildDetailRow('Penalty Amount', 'KSh ${loan.penaltyAmount.toStringAsFixed(0)}'),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Payment Breakdown (if available)
          if (breakdown != null) ...[
            Text(
              'Payment Breakdown',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildBreakdownRow('Principal', breakdown.principal),
                    _buildBreakdownRow('Interest', breakdown.interest),
                    if (breakdown.penalties > 0)
                      _buildBreakdownRow('Penalties', breakdown.penalties),
                    const Divider(),
                    _buildBreakdownRow(
                      'Total Owed',
                      breakdown.totalOwed,
                      isTotal: true,
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 32),

          // Action Buttons
          if (loan.isActive) ...[
            PrimaryButton(
              text: 'Make Payment',
              onPressed: () {
                 context.push('/repayment', extra: loan);
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton(
            onPressed: () {
              
              context.push('/repayment-history', extra: loan.id);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryColor,
              side: BorderSide(color: AppTheme.primaryColor),
              minimumSize: const Size(double.infinity, 50),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.history, size: 20),
                SizedBox(width: 8),
                Text('View Payment History'),
              ],
            ),
          ),
          ],

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade600),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownRow(String label, double amount, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isTotal ? AppTheme.primaryColor : Colors.grey.shade600,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            'KSh ${amount.toStringAsFixed(0)}',
            style: TextStyle(
              color: isTotal ? AppTheme.primaryColor : Colors.black,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              fontSize: isTotal ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }

  void _showPaymentDialog(BuildContext context, Loan loan) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Make Payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Loan: ${loan.formattedPrincipal}'),
            const SizedBox(height: 8),
            Text('Remaining: ${loan.formattedRemaining}'),
            const SizedBox(height: 16),
            const Text(
              'Payment feature will be implemented in the next sprint with M-Pesa integration.',
              style: TextStyle(fontSize: 14),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}