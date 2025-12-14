import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/core/widgets/input_field.dart';
import 'package:loan_app/features/loans_advanced/presentation/providers/advanced_loans_provider.dart';
import 'package:loan_app/features/loans_advanced/data/models/advanced_loan_models.dart';

class EarlyRepaymentCalculator extends ConsumerStatefulWidget {
  final String loanId;

  const EarlyRepaymentCalculator({super.key, required this.loanId});

  @override
  ConsumerState<EarlyRepaymentCalculator> createState() => _EarlyRepaymentCalculatorState();
}

class _EarlyRepaymentCalculatorState extends ConsumerState<EarlyRepaymentCalculator> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  
  final List<double> _quickAmounts = [5000, 10000, 20000, 50000];

  @override
  void initState() {
    super.initState();
    _amountController.text = '10000';
  }

  void _calculateSavings() async {
    if (_formKey.currentState!.validate()) {
      final amount = double.tryParse(_amountController.text) ?? 0;
      
      await ref.read(advancedLoansProvider.notifier).calculateEarlyRepayment(
        loanId: widget.loanId,
        additionalAmount: amount,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final advancedState = ref.watch(advancedLoansProvider);
    final calculation = advancedState.earlyRepaymentCalculation;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Early Repayment Calculator'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // Information Card
              Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.blue),
                          SizedBox(width: 8),
                          Text(
                            'Early Repayment Benefits',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Paying off your loan early can save you money on interest and help you become debt-free faster.',
                        style: TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Current interest rate: 20% per annum',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Amount Input
              InputField(
                label: 'Additional Payment Amount (KSh)',
                controller: _amountController,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an amount';
                  }
                  final amount = double.tryParse(value);
                  if (amount == null || amount <= 0) {
                    return 'Please enter a valid amount';
                  }
                  if (amount < 1000) {
                    return 'Minimum additional payment is KSh 1,000';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Quick Amount Buttons
              const Text(
                'Quick Amounts',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _quickAmounts.map((amount) {
                  return FilterChip(
                    label: Text('KSh ${amount.toStringAsFixed(0)}'),
                    selected: _amountController.text == amount.toStringAsFixed(0),
                    onSelected: (selected) {
                      setState(() {
                        _amountController.text = amount.toStringAsFixed(0);
                      });
                    },
                  );
                }).toList(),
              ),

              const SizedBox(height: 32),

              // Calculate Button
              PrimaryButton(
                text: 'Calculate Savings',
                onPressed: advancedState.isLoading ? () {} : _calculateSavings,
                isLoading: advancedState.isLoading,
              ),

              // Results Section
              if (calculation != null) ...[
                const SizedBox(height: 32),
                _buildResultsSection(calculation),
              ],

              // Action Button if results are available
              if (calculation != null) ...[
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () {
                    _showMakePaymentDialog(calculation.earlyRepaymentAmount);
                  },
                  child: const Text('Make Early Payment'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultsSection(EarlyRepaymentCalculation calculation) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Savings Calculation',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            _buildResultRow('Current Balance', calculation.formattedCurrentBalance),
            _buildResultRow('Additional Payment', calculation.formattedRepaymentAmount),
            _buildResultRow('Interest Savings', calculation.formattedInterestSavings, isPositive: true),
            _buildResultRow('Total Savings', calculation.formattedTotalSavings, isPositive: true),
            _buildResultRow('New Completion Date', calculation.formattedNewDate),
            _buildResultRow('Months Saved', '${calculation.monthsSaved} months', isPositive: true),
            
            const SizedBox(height: 16),
            
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.celebration, color: Colors.green.shade600),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'You could save ${calculation.formattedTotalSavings} and finish ${calculation.monthsSaved} month${calculation.monthsSaved > 1 ? 's' : ''} early!',
                      style: TextStyle(
                        color: Colors.green.shade800,
                        fontWeight: FontWeight.w500,
                      ),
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

  Widget _buildResultRow(String label, String value, {bool isPositive = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isPositive ? Colors.green : Colors.black,
              fontSize: isPositive ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }

  void _showMakePaymentDialog(double amount) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Make Early Payment'),
        content: Text(
          'Would you like to proceed with an early payment of KSh ${amount.toStringAsFixed(0)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to payment screen with the calculated amount
              // context.push('/repayment', extra: ...);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Redirecting to payment screen...'),
                ),
              );
            },
            child: const Text('Proceed to Payment'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }
}