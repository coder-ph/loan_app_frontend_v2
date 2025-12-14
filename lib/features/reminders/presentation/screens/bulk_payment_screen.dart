import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/core/widgets/input_field.dart';
import 'package:loan_app/features/loans/presentation/providers/loans_provider.dart';
import 'package:loan_app/features/repayments/presentation/providers/repayment_provider.dart';
import 'package:loan_app/core/utils/security_utils.dart';

class BulkPaymentScreen extends ConsumerStatefulWidget {
  const BulkPaymentScreen({super.key});

  @override
  ConsumerState<BulkPaymentScreen> createState() => _BulkPaymentScreenState();
}

class _BulkPaymentScreenState extends ConsumerState<BulkPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _phoneController = TextEditingController();
  
  double _selectedAmount = 0;
  bool _payTotalAmount = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(loansProvider.notifier).loadActiveLoans();
    });
  }

  void _initiateBulkPayment() async {
    if (_formKey.currentState!.validate()) {
      final amount = _payTotalAmount 
          ? ref.read(loansProvider).totalOutstanding
          : double.tryParse(_amountController.text) ?? 0;
      final phoneNumber = _phoneController.text.trim();

      _showBulkPaymentConfirmation(amount, phoneNumber);
    }
  }

  void _showBulkPaymentConfirmation(double amount, String phoneNumber) {
    final loansState = ref.read(loansProvider);
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.payments, color: Colors.blue),
            SizedBox(width: 8),
            Text('Bulk Payment Confirmation'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'You are about to make a bulk payment for all active loans:',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 16),
            _buildConfirmationDetail('Total Amount', 'KSh ${amount.toStringAsFixed(0)}'),
            _buildConfirmationDetail('Phone Number', SecurityUtils.maskPhoneNumber(phoneNumber)),
            _buildConfirmationDetail('Loans Included', '${loansState.activeLoans.length} loans'),
            const SizedBox(height: 16),
            ...loansState.activeLoans.take(3).map((loan) => 
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '• ${loan.formattedPrincipal} - ${loan.formattedRemaining}',
                  style: const TextStyle(fontSize: 12),
                ),
              )
            ).toList(),
            if (loansState.activeLoans.length > 3)
              const Text(
                '... and more',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Payment will be distributed across all active loans proportionally',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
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
              _processBulkPayment(amount, phoneNumber);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm Payment'),
          ),
        ],
      ),
    );
  }

  void _processBulkPayment(double amount, String phoneNumber) async {
    final success = await ref.read(repaymentProvider.notifier).initiateBulkRepayment(
      amount: amount,
      phoneNumber: phoneNumber,
    );

    if (success && mounted) {
      _showSuccessDialog();
    }
  }

  void _showSuccessDialog() {
    final repaymentState = ref.read(repaymentProvider);
    final response = repaymentState.repaymentResponse;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 8),
              Text('Bulk Payment Initiated'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(response?.customerMessage ?? 'Bulk payment request sent to your phone'),
              const SizedBox(height: 16),
              if (response != null) ...[
                _buildPaymentDetail('Transaction ID', response.transactionId),
                _buildPaymentDetail('Total Amount', 'KSh ${response.amountPaid.toStringAsFixed(0)}'),
              ],
              const SizedBox(height: 16),
              const Text(
                'The payment will be distributed across all your active loans.',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.go('/dashboard');
              },
              child: const Text('Back to Dashboard'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                if (response != null) {
                  context.push('/payment-status', extra: response);
                }
              },
              child: const Text('View Status'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildConfirmationDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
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

  Widget _buildPaymentDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          Text(value),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loansState = ref.watch(loansProvider);
    final repaymentState = ref.watch(repaymentProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bulk Payment'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: loansState.isLoading 
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    // Summary Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Loan Summary',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _buildLoanDetail('Total Loans', loansState.totalActiveLoans.toString()),
                            _buildLoanDetail('Total Outstanding', 'KSh ${loansState.totalOutstanding.toStringAsFixed(0)}'),
                            _buildLoanDetail('Monthly Payment', 'KSh ${loansState.totalMonthlyPayment.toStringAsFixed(0)}'),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Pay Total Option
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Checkbox(
                              value: _payTotalAmount,
                              onChanged: (value) {
                                setState(() {
                                  _payTotalAmount = value ?? false;
                                  if (_payTotalAmount) {
                                    _amountController.text = loansState.totalOutstanding.toStringAsFixed(0);
                                  }
                                });
                              },
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Pay Total Amount',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    'KSh ${loansState.totalOutstanding.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      color: AppTheme.primaryColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Custom Amount Input
                    if (!_payTotalAmount) ...[
                      InputField(
                        label: 'Payment Amount (KSh)',
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter payment amount';
                          }
                          final amount = double.tryParse(value);
                          if (amount == null || amount <= 0) {
                            return 'Please enter a valid amount';
                          }
                          if (amount > loansState.totalOutstanding) {
                            return 'Amount cannot exceed total outstanding';
                          }
                          if (amount < 100) {
                            return 'Minimum payment is KSh 100';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Phone Number Input
                    InputField(
                      label: 'M-Pesa Phone Number',
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your M-Pesa phone number';
                        }
                        final cleaned = value.replaceAll(RegExp(r'[^\d]'), '');
                        if (cleaned.length < 9 || cleaned.length > 12) {
                          return 'Please enter a valid phone number';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 8),
                    Text(
                      'Enter your M-Pesa registered phone number',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Submit Button
                    PrimaryButton(
                      text: 'Initiate Bulk Payment',
                      onPressed: repaymentState.isLoading ? () {} : _initiateBulkPayment,
                      isLoading: repaymentState.isLoading,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildLoanDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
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

  @override
  void dispose() {
    _amountController.dispose();
    _phoneController.dispose();
    super.dispose();
  }
}