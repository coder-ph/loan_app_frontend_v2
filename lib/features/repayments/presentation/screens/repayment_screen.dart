
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/core/widgets/input_field.dart';
import 'package:loan_app/features/repayments/presentation/providers/repayment_provider.dart';
import 'package:loan_app/features/loans/data/models/loan_models.dart';
import 'package:loan_app/core/utils/security_utils.dart';
import 'package:loan_app/core/utils/security_utils.dart';

class RepaymentScreen extends ConsumerStatefulWidget {
  final Loan loan;

  const RepaymentScreen({super.key, required this.loan});

  @override
  ConsumerState<RepaymentScreen> createState() => _RepaymentScreenState();
}

class _RepaymentScreenState extends ConsumerState<RepaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _phoneController = TextEditingController();
  
  final List<double> _quickAmounts = [500, 1000, 2000, 5000, 10000];

  @override
  void initState() {
    super.initState();
    // Set default amount to remaining balance
    _amountController.text = widget.loan.remainingBalance.toStringAsFixed(0);
  }

  void _initiateRepayment() async {
    if (_formKey.currentState!.validate()) {
      final amount = double.tryParse(_amountController.text) ?? 0;
      final phoneNumber = _phoneController.text.trim();

      // Show security confirmation dialog
      _showSecurityConfirmationDialog(amount, phoneNumber);
    }
  }

  void _showSecurityConfirmationDialog(double amount, String phoneNumber) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.security, color: Colors.blue),
            SizedBox(width: 8),
            Text('Security Confirmation'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Please confirm your payment details:',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 16),
            _buildConfirmationDetail('Amount', 'KSh ${amount.toStringAsFixed(0)}'),
            _buildConfirmationDetail('Phone Number', SecurityUtils.maskPhoneNumber(phoneNumber)),
            _buildConfirmationDetail('Loan ID', widget.loan.id.substring(0, 8) + '...'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber, color: Colors.orange, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ensure this is your M-Pesa registered number',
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
              _processPaymentRequest(amount, phoneNumber);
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

  void _processPaymentRequest(double amount, String phoneNumber) async {
    final success = await ref.read(repaymentProvider.notifier).initiateRepayment(
      loanId: widget.loan.id,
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
              Text('Payment Initiated'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(response?.customerMessage ?? 'Payment request sent to your phone'),
              const SizedBox(height: 16),
              if (response != null) ...[
                _buildPaymentDetail('Transaction ID', response.transactionId),
                _buildPaymentDetail('Amount', 'KSh ${response.amountPaid.toStringAsFixed(0)}'),
                if (response.penalties > 0)
                  _buildPaymentDetail('Penalties', 'KSh ${response.penalties.toStringAsFixed(0)}'),
              ],
              const SizedBox(height: 16),
              const Text(
                'Please check your phone to complete the M-Pesa payment.',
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
                // Navigate to payment status screen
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

  void _showErrorDialog(String error) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.error_outline, color: Colors.red),
              SizedBox(width: 8),
              Text('Payment Failed'),
            ],
          ),
          content: Text(error),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('OK'),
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
    final repaymentState = ref.watch(repaymentProvider);

    // Show error dialog if there's an error
    if (repaymentState.error != null && !repaymentState.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showErrorDialog(repaymentState.error!);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Make Payment'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // Loan Summary Card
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
                      _buildLoanDetail('Principal', widget.loan.formattedPrincipal),
                      _buildLoanDetail('Remaining Balance', widget.loan.formattedRemaining),
                      _buildLoanDetail('Due Date', widget.loan.formattedDueDate),
                      _buildLoanDetail('Status', widget.loan.dueStatus),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Amount Input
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
                  if (amount > widget.loan.remainingBalance) {
                    return 'Amount cannot exceed remaining balance';
                  }
                  if (amount < 100) {
                    return 'Minimum payment is KSh 100';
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

              const SizedBox(height: 24),

              // Phone Number Input
              InputField(
                label: 'M-Pesa Phone Number',
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                validator: (value) {
  if (value == null || value.isEmpty) {
    return 'Please enter your M-Pesa phone number';
  }
  // Enhanced Kenyan phone number validation
  final cleaned = value.replaceAll(RegExp(r'[^\d]'), '');
  
  // Accepts: 07..., 7..., 254..., +254...
  final phoneRegex = RegExp(r'^(?:254|\+254|0)?(7[0-9]{8})$');
  
  if (!phoneRegex.hasMatch(value)) {
    return 'Please enter a valid Kenyan phone number (e.g., 0712345678)';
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

              // M-Pesa Instructions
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
                            'M-Pesa Payment Instructions',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '1. Enter your M-Pesa registered phone number\n'
                        '2. Enter the payment amount\n'
                        '3. Tap "Initiate Payment"\n'
                        '4. Check your phone for M-Pesa prompt\n'
                        '5. Enter your M-Pesa PIN to complete',
                        style: TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Transaction fee: KSh 0-33 depending on amount',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Submit Button
              PrimaryButton(
                text: 'Initiate M-Pesa Payment',
                onPressed: repaymentState.isLoading ? () {} : _initiateRepayment,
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