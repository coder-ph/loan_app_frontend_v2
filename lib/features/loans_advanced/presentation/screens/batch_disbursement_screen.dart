import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/loans_advanced/presentation/providers/disbursement_provider.dart';
import 'package:loan_app/features/loans/data/models/loan_models.dart';
import 'package:loan_app/features/loans_advanced/data/models/disbursement_models.dart';

class BatchDisbursementScreen extends ConsumerStatefulWidget {
  const BatchDisbursementScreen({super.key});

  @override
  ConsumerState<BatchDisbursementScreen> createState() => _BatchDisbursementScreenState();
}

class _BatchDisbursementScreenState extends ConsumerState<BatchDisbursementScreen> {
  String _selectedMethod = 'M_PESA';
  final List<String> _disbursementMethods = ['M_PESA', 'BANK_TRANSFER'];
  final _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(disbursementProvider.notifier).loadPendingDisbursementLoans();
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _processBatchDisbursement() async {
    final selectedLoans = ref.read(disbursementProvider).selectedLoans;
    
    if (selectedLoans.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one loan')),
      );
      return;
    }

    final request = BatchDisbursementRequest(
      loanIds: selectedLoans,
      disbursementMethod: _selectedMethod,
      transactionNotes: _notesController.text.isEmpty ? null : _notesController.text,
    );

    final success = await ref.read(disbursementProvider.notifier).processBatchDisbursement(request);

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Batch disbursement initiated successfully')),
      );
    }
  }

  void _selectAllLoans() {
    ref.read(disbursementProvider.notifier).selectAllLoans();
  }

  void _clearSelection() {
    ref.read(disbursementProvider.notifier).clearSelection();
  }

  @override
  Widget build(BuildContext context) {
    final disbursementState = ref.watch(disbursementProvider);
    final selectedCount = disbursementState.selectedLoans.length;
    final totalAmount = _calculateTotalAmount(disbursementState);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Batch Disbursement'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Batch Settings Card
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Batch Disbursement Settings',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Disbursement Method
                  const Text('Disbursement Method:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _selectedMethod,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (String? newValue) {
                      setState(() {
                        _selectedMethod = newValue!;
                      });
                    },
                    items: _disbursementMethods.map((String method) {
                      return DropdownMenuItem<String>(
                        value: method,
                        child: Text(_getMethodDisplayName(method)),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 16),

                  // Transaction Notes
                  TextFormField(
                    controller: _notesController,
                    decoration: const InputDecoration(
                      labelText: 'Batch Notes (Optional)',
                      hintText: 'Notes for this batch disbursement',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),

                  const SizedBox(height: 16),

                  // Selection Summary
                  if (selectedCount > 0) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Batch Summary',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text('• $selectedCount loans selected'),
                          Text('• Total Amount: KSh ${totalAmount.toStringAsFixed(0)}'),
                          Text('• Method: ${_getMethodDisplayName(_selectedMethod)}'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          ),

          // Selection Actions
          if (selectedCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppTheme.primaryColor.withOpacity(0.1),
              child: Row(
                children: [
                  Text(
                    '$selectedCount loans selected',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _clearSelection,
                    child: const Text('Clear All'),
                  ),
                  const SizedBox(width: 8),
                  PrimaryButton(
                    onPressed: _processBatchDisbursement,
                    text: 'Process Batch',
                    isSmall: true,
                  ),
                ],
              ),
            ),

          // Loans List
          Expanded(
            child: disbursementState.isLoading && disbursementState.pendingDisbursementLoans.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : disbursementState.pendingDisbursementLoans.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        itemCount: disbursementState.pendingDisbursementLoans.length,
                        itemBuilder: (context, index) {
                          final loan = disbursementState.pendingDisbursementLoans[index];
                          final isSelected = disbursementState.selectedLoans.contains(loan.id);

                          return BatchLoanListItem(
                            loan: loan,
                            isSelected: isSelected,
                            onSelectionChanged: (selected) {
                              ref.read(disbursementProvider.notifier).toggleLoanSelection(loan.id);
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: disbursementState.pendingDisbursementLoans.isNotEmpty
          ? FloatingActionButton(
              onPressed: _selectAllLoans,
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              child: const Icon(Icons.checklist),
            )
          : null,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.credit_card_off,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          const Text(
            'No Pending Disbursements',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'All approved loans have been disbursed',
            style: TextStyle(color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  double _calculateTotalAmount(DisbursementState state) {
    double total = 0;
    for (final loanId in state.selectedLoans) {
      final loan = state.pendingDisbursementLoans.firstWhere(
        (loan) => loan.id == loanId,
        orElse: () => Loan(
          id: '',
          principalAmount: 0,
          interestRate: 0,
          totalAmount: 0,
          amountPaid: 0,
          penaltyAmount: 0,
          penaltyRate: 0,
          dueDate: DateTime.now(),
          status: 'ACTIVE',
          userId: '',
          applicationId: '',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
      total += loan.principalAmount;
    }
    return total;
  }

  String _getMethodDisplayName(String method) {
    switch (method) {
      case 'M_PESA':
        return 'M-Pesa Mobile Money';
      case 'BANK_TRANSFER':
        return 'Bank Transfer';
      default:
        return method;
    }
  }
}

class BatchLoanListItem extends StatelessWidget {
  final Loan loan;
  final bool isSelected;
  final Function(bool) onSelectionChanged;

  const BatchLoanListItem({
    super.key,
    required this.loan,
    required this.isSelected,
    required this.onSelectionChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Checkbox(
          value: isSelected,
          onChanged: (value) => onSelectionChanged(value ?? false),
        ),
        title: Text(
          'KSh ${loan.principalAmount.toStringAsFixed(0)}',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('Applicant: User ${loan.userId.substring(0, 8)}'),
            Text('Term: 12 months'), // This would come from loan details
          ],
        ),
        trailing: Icon(
          Icons.credit_card,
          color: AppTheme.primaryColor,
        ),
        onTap: () => onSelectionChanged(!isSelected),
      ),
    );
  }
}