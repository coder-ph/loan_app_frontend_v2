import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/core/widgets/input_field.dart';
import 'package:loan_app/features/loans_advanced/presentation/providers/advanced_loans_provider.dart';
import 'package:loan_app/features/loans_advanced/data/models/advanced_loan_models.dart';

class LoanRestructuringScreen extends ConsumerStatefulWidget {
  final String loanId;

  const LoanRestructuringScreen({super.key, required this.loanId});

  @override
  ConsumerState<LoanRestructuringScreen> createState() => _LoanRestructuringScreenState();
}

class _LoanRestructuringScreenState extends ConsumerState<LoanRestructuringScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  final _amountController = TextEditingController();
  final _termController = TextEditingController();
  
  String _requestType = 'term_extension'; // 'term_extension', 'amount_reduction', 'both'

  @override
  void initState() {
    super.initState();
    // Load existing restructuring requests
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(advancedLoansProvider.notifier).loadRestructuringRequests();
    });
  }

  void _submitRequest() async {
    if (_formKey.currentState!.validate()) {
      // Generate a temporary ID using timestamp (backend will assign the real one)
      final temporaryId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
      
      final request = RestructuringRequest(
        id: temporaryId, // Add the required id parameter
        loanId: widget.loanId,
        reason: _reasonController.text.trim(),
        requestedAmount: _requestType != 'term_extension' ? double.tryParse(_amountController.text) : null,
        requestedTerm: _requestType != 'amount_reduction' ? int.tryParse(_termController.text) : null,
        status: 'PENDING',
        createdAt: DateTime.now(),
      );

      final success = await ref.read(advancedLoansProvider.notifier).submitRestructuringRequest(request);

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Restructuring request submitted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _formKey.currentState?.reset();
        _reasonController.clear();
        _amountController.clear();
        _termController.clear();
        setState(() {
          _requestType = 'term_extension';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final advancedState = ref.watch(advancedLoansProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Loan Restructuring'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  // Information Card
                  Card(
                    color: Colors.orange.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.info_outline, color: Colors.orange),
                              SizedBox(width: 8),
                              Text(
                                'Loan Restructuring',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'If you\'re facing difficulties with your loan repayments, you can request to restructure your loan terms.',
                            style: TextStyle(fontSize: 14),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'All requests are subject to approval.',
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

                  // Request Form
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Request Type',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: _requestType,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'term_extension',
                              child: Text('Extend Loan Term'),
                            ),
                            DropdownMenuItem(
                              value: 'amount_reduction',
                              child: Text('Reduce Monthly Amount'),
                            ),
                            DropdownMenuItem(
                              value: 'both',
                              child: Text('Both Term Extension and Amount Reduction'),
                            ),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _requestType = value!;
                            });
                          },
                        ),

                        const SizedBox(height: 16),

                        // Amount Field (conditionally shown)
                        if (_requestType != 'term_extension')
                          InputField(
                            label: 'Requested Monthly Amount (KSh)',
                            controller: _amountController,
                            keyboardType: TextInputType.number,
                            validator: _requestType != 'term_extension' ? (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter requested amount';
                              }
                              final amount = double.tryParse(value);
                              if (amount == null || amount <= 0) {
                                return 'Please enter a valid amount';
                              }
                              return null;
                            } : null,
                          ),

                        // Term Field (conditionally shown)
                        if (_requestType != 'amount_reduction')
                          InputField(
                            label: 'Requested Loan Term (Months)',
                            controller: _termController,
                            keyboardType: TextInputType.number,
                            validator: _requestType != 'amount_reduction' ? (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter loan term';
                              }
                              final term = int.tryParse(value);
                              if (term == null || term <= 0) {
                                return 'Please enter a valid term';
                              }
                              return null;
                            } : null,
                          ),

                        const SizedBox(height: 16),

                        InputField(
                          label: 'Reason for Restructuring',
                          controller: _reasonController,
                          maxLines: 3,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please explain why you need to restructure';
                            }
                            if (value.length < 20) {
                              return 'Please provide more details (at least 20 characters)';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 32),

                        PrimaryButton(
                          text: 'Submit Request',
                          onPressed: advancedState.isLoading ? () {} : _submitRequest,
                          isLoading: advancedState.isLoading,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Previous Requests
                  if (advancedState.restructuringRequests.isNotEmpty) ...[
                    const Text(
                      'Previous Requests',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...advancedState.restructuringRequests.map((request) => 
                      _buildRequestCard(request)
                    ).toList(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestCard(RestructuringRequest request) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  request.reason.length > 50 
                      ? '${request.reason.substring(0, 50)}...' 
                      : request.reason,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: request.statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: request.statusColor),
                  ),
                  child: Text(
                    request.statusDisplay,
                    style: TextStyle(
                      color: request.statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (request.requestedAmount != null)
              Text('Requested Amount: ${request.formattedRequestedAmount}'),
            if (request.requestedTerm != null)
              Text('Requested Term: ${request.formattedRequestedTerm}'),
            const SizedBox(height: 8),
            Text(
              'Submitted: ${request.formattedCreatedAt}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _amountController.dispose();
    _termController.dispose();
    super.dispose();
  }
}