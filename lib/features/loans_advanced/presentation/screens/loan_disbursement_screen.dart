import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/loans_advanced/presentation/providers/disbursement_provider.dart';
import 'package:loan_app/features/loans/presentation/providers/loans_provider.dart';
import 'package:loan_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:loan_app/features/loans_advanced/data/models/disbursement_models.dart';
import 'package:loan_app/shared/models/user_model.dart';
import 'package:loan_app/features/loans/data/models/loan_models.dart';

class LoanDisbursementScreen extends ConsumerStatefulWidget {
  final String loanId;

  const LoanDisbursementScreen({super.key, required this.loanId});

  @override
  ConsumerState<LoanDisbursementScreen> createState() => _LoanDisbursementScreenState();
}

class _LoanDisbursementScreenState extends ConsumerState<LoanDisbursementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();
  final _bankDetailsController = TextEditingController();
  
  String _selectedMethod = 'M_PESA';
  final List<String> _disbursementMethods = ['M_PESA', 'BANK_TRANSFER', 'CASH'];
  bool _isProcessing = false;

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
    _phoneController.dispose();
    _notesController.dispose();
    _bankDetailsController.dispose();
    super.dispose();
  }

  Future<void> _submitDisbursement() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isProcessing = true;
    });

    final loanState = ref.read(loansProvider);
    final selectedLoan = loanState.selectedLoan;
    final currentUser = _getCurrentUser();
    
    if (selectedLoan == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Loan details not loaded')),
        );
        setState(() {
          _isProcessing = false;
        });
      }
      return;
    }

    if (currentUser == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User not authenticated')),
        );
        setState(() {
          _isProcessing = false;
        });
      }
      return;
    }

    // Pre-fill phone number if not already filled and user has a phone
    if (_phoneController.text.isEmpty && currentUser.phone.isNotEmpty) {
      _phoneController.text = currentUser.phone;
    }

    // Handle nullable applicationId - use loanId as fallback
    final applicationId = selectedLoan.applicationId ?? widget.loanId;

    final request = DisbursementRequest(
      loanId: widget.loanId,
      applicationId: applicationId, // Now using the safe variable
      amount: selectedLoan.principalAmount,
      recipientPhone: _phoneController.text,
      recipientName: currentUser.fullName,
      disbursementMethod: _selectedMethod,
      bankAccountDetails: _selectedMethod == 'BANK_TRANSFER' ? _bankDetailsController.text : null,
      transactionNotes: _notesController.text.isEmpty ? null : _notesController.text,
    );

    final success = await ref.read(disbursementProvider.notifier).disburseSingleLoan(request);

    if (mounted) {
      setState(() {
        _isProcessing = false;
      });

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Loan disbursement initiated successfully')),
        );
        context.pop();
      }
    }
  }

  UserModel? _getCurrentUser() {
    final authState = ref.read(authProvider);
    return authState.user;
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  // Fix: Handle nullable applicationId
  String _formatApplicationId(String? applicationId) {
    if (applicationId == null || applicationId.isEmpty) return 'N/A';
    if (applicationId.length <= 8) return applicationId;
    return 'APP${applicationId.substring(0, 8)}';
  }

  @override
  Widget build(BuildContext context) {
    final disbursementState = ref.watch(disbursementProvider);
    final loanState = ref.watch(loansProvider);
    final authState = ref.watch(authProvider);
    
    final selectedLoan = loanState.selectedLoan;
    final currentUser = authState.user;

    // Determine if submit button should be enabled
    final isLoading = loanState.isLoading || disbursementState.isLoading || _isProcessing;
    final isSubmitEnabled = !isLoading && selectedLoan != null && currentUser != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Disburse Loan'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Loan Summary Card
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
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
                            if (selectedLoan != null && currentUser != null) ...[
                              _buildSummaryRow('Loan Amount', selectedLoan.formattedPrincipal),
                              _buildSummaryRow('Applicant', currentUser.fullName),
                              _buildSummaryRow('Application ID', _formatApplicationId(selectedLoan.applicationId)),
                              _buildSummaryRow('Due Date', _formatDate(selectedLoan.dueDate)),
                              _buildSummaryRow('Status', selectedLoan.statusDisplay),
                              if (currentUser.phone.isNotEmpty)
                                _buildSummaryRow('User Phone', currentUser.phone),
                            ] else if (selectedLoan != null) ...[
                              _buildSummaryRow('Loan Amount', selectedLoan.formattedPrincipal),
                              _buildSummaryRow('Application ID', _formatApplicationId(selectedLoan.applicationId)),
                              _buildSummaryRow('Due Date', _formatDate(selectedLoan.dueDate)),
                              _buildSummaryRow('Status', selectedLoan.statusDisplay),
                              _buildSummaryRow('Applicant', 'Loading user...'),
                            ] else ...[
                              const Text('Loan details not available'),
                            ],
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Disbursement Method
                    const Text(
                      'Disbursement Method',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedMethod,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'Select disbursement method',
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
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please select a disbursement method';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Recipient Phone Number
                    TextFormField(
                      controller: _phoneController,
                      decoration: InputDecoration(
                        labelText: 'Recipient Phone Number',
                        hintText: currentUser?.phone ?? '254712345678',
                        border: const OutlineInputBorder(),
                        prefixText: '+',
                        suffixIcon: currentUser?.phone.isNotEmpty == true
                            ? IconButton(
                                icon: const Icon(Icons.contact_phone),
                                onPressed: () {
                                  setState(() {
                                    _phoneController.text = currentUser!.phone;
                                  });
                                },
                                tooltip: 'Use my phone number',
                              )
                            : null,
                      ),
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter phone number';
                        }
                        if (!RegExp(r'^[0-9]{9,12}$').hasMatch(value)) {
                          return 'Please enter a valid phone number';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Bank Details (Conditional)
                    if (_selectedMethod == 'BANK_TRANSFER')
                      TextFormField(
                        controller: _bankDetailsController,
                        decoration: const InputDecoration(
                          labelText: 'Bank Account Details',
                          hintText: 'Account number, bank name, branch',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 2,
                        validator: (value) {
                          if (_selectedMethod == 'BANK_TRANSFER' && (value == null || value.isEmpty)) {
                            return 'Please provide bank account details';
                          }
                          return null;
                        },
                      ),

                    if (_selectedMethod == 'BANK_TRANSFER')
                      const SizedBox(height: 16),

                    // Transaction Notes
                    TextFormField(
                      controller: _notesController,
                      decoration: const InputDecoration(
                        labelText: 'Transaction Notes (Optional)',
                        hintText: 'Any additional notes for this disbursement',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),

                    const SizedBox(height: 24),

                    // Amount Confirmation
                    if (selectedLoan != null)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info, color: Colors.blue.shade600),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Disbursement Amount',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${selectedLoan.formattedPrincipal} will be disbursed to ${currentUser?.fullName ?? 'the recipient'}',
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  if (currentUser != null) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      'Recipient: ${currentUser.fullName}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 32),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSubmitEnabled ? _submitDisbursement : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _isProcessing
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : const Text(
                                'Initiate Disbursement',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Cancel Button
                    OutlinedButton(
                      onPressed: isLoading ? null : () => context.pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryColor,
                        side: BorderSide(color: AppTheme.primaryColor),
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      child: const Text('Cancel'),
                    ),

                    // Error Display
                    if (loanState.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          'Loan Error: ${loanState.error!}',
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    
                    if (disbursementState.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          'Disbursement Error: ${disbursementState.error!}',
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    
                    if (authState.user == null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          'Authentication required',
                          style: const TextStyle(color: Colors.orange),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _getMethodDisplayName(String method) {
    switch (method) {
      case 'M_PESA':
        return 'M-Pesa Mobile Money';
      case 'BANK_TRANSFER':
        return 'Bank Transfer';
      case 'CASH':
        return 'Cash Disbursement';
      default:
        return method;
    }
  }
}