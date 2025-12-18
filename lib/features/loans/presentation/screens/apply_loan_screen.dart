import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/input_field.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/loans/presentation/providers/loan_application_provider.dart';

class ApplyLoanScreen extends ConsumerStatefulWidget {
  const ApplyLoanScreen({super.key});

  @override
  ConsumerState<ApplyLoanScreen> createState() => _ApplyLoanScreenState();
}

class _ApplyLoanScreenState extends ConsumerState<ApplyLoanScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _purposeController = TextEditingController();
  final _termController = TextEditingController(text: '12');
  
  final List<String> _purposeSuggestions = [
    'Business expansion',
    'Equipment purchase',
    'Inventory restocking',
    'Working capital',
    'Debt consolidation',
    'Home improvement',
    'Education fees',
    'Medical expenses',
    'Vehicle purchase',
    'Agricultural inputs',
    'Other'
  ];

  final List<int> _termOptions = [3, 6, 12, 18, 24];

  @override
  void initState() {
    super.initState();
    // Reset state when screen is opened
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(loanApplicationProvider.notifier).resetState();
    });
  }

  void _submitApplication() async {
    if (_formKey.currentState!.validate()) {
      final amount = double.tryParse(_amountController.text) ?? 0;
      final purpose = _purposeController.text.trim();
      final term = int.tryParse(_termController.text) ?? 12;

      final success = await ref.read(loanApplicationProvider.notifier).submitApplication(
        amount: amount,
        purpose: purpose,
        term: term,
      );

      if (success && mounted) {
        // Show success dialog
        _showSuccessDialog();
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
          backgroundColor: Theme.of(context).colorScheme.surface,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle,
                    size: 40,
                    color: Colors.green,
                  ),
                ),
                
                const SizedBox(height: 20),
                
                // Title
                Text(
                  'Application Submitted',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                
                const SizedBox(height: 12),
                
                // Message
                Text(
                  'Your loan application has been submitted successfully! '
                  'You will be notified once it is reviewed.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          context.push('/dashboard');
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          side: BorderSide(color: AppTheme.primaryColor),
                        ),
                        child: Text(
                          'Dashboard',
                          style: TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          ref.read(loanApplicationProvider.notifier).resetState();
                          _formKey.currentState?.reset();
                          _amountController.clear();
                          _purposeController.clear();
                          _termController.text = '12';
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Apply Again',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showExistingApplicationDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
          backgroundColor: Theme.of(context).colorScheme.surface,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.hourglass_top_rounded,
                    size: 40,
                    color: AppTheme.primaryColor,
                  ),
                ),
                
                const SizedBox(height: 20),
                
                // Title
                Text(
                  'Application Pending',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                
                const SizedBox(height: 12),
                
                // Message
                Text(
                  'You already have a loan application that is currently being reviewed.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                
                const SizedBox(height: 8),
                
                Text(
                  'Please wait for your existing application to be processed before submitting a new one.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          context.push('/my-applications'); // CHANGED: context.push instead of context.go
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          side: BorderSide(color: AppTheme.primaryColor),
                        ),
                        child: Text(
                          'View Applications',
                          style: TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'OK',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ).then((_) {
      // Clear the flag after dialog is closed
      ref.read(loanApplicationProvider.notifier).clearExistingApplicationFlag();
    });
  }

  @override
  Widget build(BuildContext context) {
    final applicationState = ref.watch(loanApplicationProvider);

    // Show existing application dialog
    if (applicationState.hasExistingApplication && !applicationState.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showExistingApplicationDialog();
      });
    }

    // Show error dialog if there's an error (not 409)
    if (applicationState.error != null && 
        !applicationState.hasExistingApplication && 
        !applicationState.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
              backgroundColor: Theme.of(context).colorScheme.surface,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Icon
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.error_outline,
                        size: 40,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Title
                    Text(
                      'Submission Failed',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Message
                    Text(
                      applicationState.error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'OK',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Apply for Loan'),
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
              const SizedBox(height: 20),
              
              // Loan Amount
              InputField(
                label: 'Loan Amount (KSh)',
                controller: _amountController,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter loan amount';
                  }
                  final amount = double.tryParse(value);
                  if (amount == null || amount <= 0) {
                    return 'Please enter a valid amount';
                  }
                  if (amount < 1000) {
                    return 'Minimum loan amount is KSh 1,000';
                  }
                  if (amount > 1000000) {
                    return 'Maximum loan amount is KSh 1,000,000';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Loan Purpose
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Loan Purpose',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey.shade700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _purposeController.text.isEmpty ? null : _purposeController.text,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Select or enter purpose',
                    ),
                    items: [
                      ..._purposeSuggestions.map((purpose) => DropdownMenuItem(
                            value: purpose,
                            child: Text(purpose),
                          )),
                      const DropdownMenuItem(
                        value: 'custom',
                        child: Text('Other (specify below)'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != 'custom') {
                        _purposeController.text = value ?? '';
                      } else {
                        _purposeController.clear();
                        FocusScope.of(context).requestFocus(FocusNode());
                      }
                    },
                    validator: (value) {
                      if (_purposeController.text.isEmpty) {
                        return 'Please select or enter loan purpose';
                      }
                      return null;
                    },
                  ),
                  if (_purposeController.text.isEmpty || 
                      !_purposeSuggestions.contains(_purposeController.text))
                    const SizedBox(height: 16),
                  if (_purposeController.text.isEmpty || 
                      !_purposeSuggestions.contains(_purposeController.text))
                    InputField(
                      label: 'Specify Purpose',
                      controller: _purposeController,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter loan purpose';
                        }
                        if (value.length < 10) {
                          return 'Please provide more details about the purpose';
                        }
                        return null;
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Loan Term
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Loan Term (Months)',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey.shade700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    value: int.tryParse(_termController.text) ?? 12,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    items: _termOptions.map((term) => DropdownMenuItem(
                          value: term,
                          child: Text('$term months'),
                        )).toList(),
                    onChanged: (value) {
                      _termController.text = value?.toString() ?? '12';
                    },
                    validator: (value) {
                      if (value == null || value <= 0) {
                        return 'Please select loan term';
                      }
                      return null;
                    },
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // Terms and Conditions
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Terms & Conditions',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '• Interest rate: 20% per annum\n'
                        '• Penalty rate: 5% monthly on overdue amounts\n'
                        '• Minimum loan amount: KSh 1,000\n'
                        '• Maximum loan amount: KSh 1,000,000\n'
                        '• Applications are subject to approval\n'
                        '• Late payments may affect your credit score',
                        style: TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Icon(Icons.info_outline, color: AppTheme.primaryColor, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'By submitting, you agree to our terms and conditions',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Submit Button
              PrimaryButton(
                text: 'Submit Application',
                onPressed: applicationState.isLoading ? () {} : _submitApplication,
                isLoading: applicationState.isLoading,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _purposeController.dispose();
    _termController.dispose();
    super.dispose();
  }
}