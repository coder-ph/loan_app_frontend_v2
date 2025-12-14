
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/repayments/presentation/providers/repayment_provider.dart';
import 'package:loan_app/features/repayments/data/models/repayment_models.dart';
import 'package:loan_app/features/repayments/data/models/payment_status_models.dart';

class PaymentStatusScreen extends ConsumerStatefulWidget {
  final RepaymentResponse repaymentResponse;

  const PaymentStatusScreen({super.key, required this.repaymentResponse});

  @override
  ConsumerState<PaymentStatusScreen> createState() => _PaymentStatusScreenState();
}

class _PaymentStatusScreenState extends ConsumerState<PaymentStatusScreen> {
  @override
  void initState() {
    super.initState();
    // Ensure polling is active when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final repaymentState = ref.read(repaymentProvider);
      if (!repaymentState.isPolling && repaymentState.paymentStatus == null) {
        ref.read(repaymentProvider.notifier).initiatePolling(widget.repaymentResponse.transactionId);
      }
    });
  }

  void _showPaymentHelp() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.help_outline, color: Colors.blue),
            SizedBox(width: 8),
            Text('Payment Help'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'If you haven\'t received the M-Pesa prompt:',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              _buildHelpItem('Check if the phone number is correct'),
              _buildHelpItem('Ensure you have sufficient airtime'),
              _buildHelpItem('Wait 1-2 minutes and try again'),
              _buildHelpItem('Check your phone signal strength'),
              _buildHelpItem('Restart your phone if issues persist'),
              const SizedBox(height: 16),
              const Text(
                'M-Pesa Support:',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              _buildContactItem('M-Pesa Support', '0703 000 000'),
              _buildContactItem('Safaricom Customer Care', '100'),
              _buildContactItem('Emergency Support', '0722 000 000'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Note: M-Pesa prompts may take 1-2 minutes to arrive. '
                  'If payment fails, you will not be charged.',
                  style: TextStyle(fontSize: 12, color: Colors.orange),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.circle, size: 6, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Widget _buildContactItem(String label, String number) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          GestureDetector(
            onTap: () {
              // In a real app, this would launch the dialer
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Calling $number...'),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            child: Row(
              children: [
                const Icon(Icons.phone, size: 16, color: Colors.blue),
                const SizedBox(width: 4),
                Text(
                  number,
                  style: const TextStyle(
                    color: Colors.blue,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showPaymentDetails() {
    final repaymentState = ref.read(repaymentProvider);
    final paymentStatus = repaymentState.paymentStatus;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Payment Details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailItem('Transaction ID', widget.repaymentResponse.transactionId),
              _buildDetailItem('Checkout Request ID', widget.repaymentResponse.checkoutRequestId),
              _buildDetailItem('Amount', 'KSh ${widget.repaymentResponse.amountPaid.toStringAsFixed(0)}'),
              _buildDetailItem('Total Due', 'KSh ${widget.repaymentResponse.totalDue.toStringAsFixed(0)}'),
              if (widget.repaymentResponse.penalties > 0)
                _buildDetailItem('Penalties', 'KSh ${widget.repaymentResponse.penalties.toStringAsFixed(0)}'),
              if (paymentStatus?.mpesaCode != null)
                _buildDetailItem('M-Pesa Code', paymentStatus!.mpesaCode!),
              _buildDetailItem('Initiated', _formatDateTime(DateTime.now())),
              if (paymentStatus?.completedAt != null)
                _buildDetailItem('Completed', _formatDateTime(paymentStatus!.completedAt!)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.repaymentResponse.customerMessage,
                  style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontFamily: 'Monospace'),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  void _retryPayment() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Retry Payment'),
        content: const Text(
          'This will initiate a new payment request. '
          'Make sure your M-Pesa registered number is correct.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.pop(); // Go back to repayment screen
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repaymentState = ref.watch(repaymentProvider);
    final paymentStatus = repaymentState.paymentStatus;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Status'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Stop polling when leaving the screen
            ref.read(repaymentProvider.notifier).stopPolling();
            context.pop();
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showPaymentDetails,
            tooltip: 'View Payment Details',
          ),
          if (paymentStatus != null && paymentStatus.isFailed)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _retryPayment,
              tooltip: 'Retry Payment',
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Status Icon with Animation
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: _getStatusColor(paymentStatus).withOpacity(0.1),
                shape: BoxShape.circle,
                boxShadow: [
                  if (repaymentState.isPolling)
                    BoxShadow(
                      color: _getStatusColor(paymentStatus).withOpacity(0.3),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    _getStatusIcon(paymentStatus),
                    size: 50,
                    color: _getStatusColor(paymentStatus),
                  ),
                  if (repaymentState.isPolling)
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(_getStatusColor(paymentStatus)),
                      strokeWidth: 3,
                    ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Status Text
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                _getStatusTitle(paymentStatus),
                key: ValueKey(paymentStatus?.status ?? 'loading'),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 16),

            // Status Message
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                _getStatusMessage(paymentStatus),
                key: ValueKey(paymentStatus?.status ?? 'loading_message'),
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 32),

            // Payment Details Card
            if (paymentStatus != null) ...[
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      _buildDetailRow('Transaction ID', widget.repaymentResponse.transactionId),
                      _buildDetailRow('Amount', 'KSh ${widget.repaymentResponse.amountPaid.toStringAsFixed(0)}'),
                      if (paymentStatus.mpesaCode != null)
                        _buildDetailRow('M-Pesa Code', paymentStatus.mpesaCode!),
                      if (paymentStatus.completedAt != null)
                        _buildDetailRow(
                          'Completed',
                          '${paymentStatus.completedAt!.day}/${paymentStatus.completedAt!.month}/${paymentStatus.completedAt!.year} ${paymentStatus.completedAt!.hour}:${paymentStatus.completedAt!.minute.toString().padLeft(2, '0')}',
                        ),
                      if (paymentStatus.description != null && paymentStatus.isFailed)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            paymentStatus.description!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.red,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Loading Indicator and Status
            if (repaymentState.isPolling) ...[
              Column(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Checking payment status... (${repaymentState.paymentStatus != null ? 'Polling' : 'Initializing'})',
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This may take a few moments',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],

            // Action Buttons
            if (paymentStatus != null && paymentStatus.isCompleted) ...[
              PrimaryButton(
                text: 'View Transaction History',
                onPressed: () {
                  context.push('/transactions');
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  context.go('/dashboard');
                },
                child: const Text('Back to Dashboard'),
              ),
            ] else if (paymentStatus != null && paymentStatus.isFailed) ...[
              PrimaryButton(
                text: 'Try Again',
                onPressed: _retryPayment,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  context.go('/dashboard');
                },
                child: const Text('Back to Dashboard'),
              ),
            ] else if (!repaymentState.isPolling && paymentStatus == null) ...[
              PrimaryButton(
                text: 'Check Status Again',
                onPressed: () {
                  ref.read(repaymentProvider.notifier).initiatePolling(widget.repaymentResponse.transactionId);
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  context.go('/dashboard');
                },
                child: const Text('Back to Dashboard'),
              ),
            ],

            const SizedBox(height: 24),

            // Help Section
            if (repaymentState.isPolling || paymentStatus?.isPending == true) ...[
              const Divider(),
              const SizedBox(height: 16),
              Column(
                children: [
                  TextButton.icon(
                    onPressed: _showPaymentHelp,
                    icon: const Icon(Icons.help_outline, size: 20),
                    label: const Text(
                      'Need help with payment?',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Having issues with M-Pesa? Get assistance',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(PaymentStatus? status) {
    if (status == null) return Colors.orange;
    return status.statusColor;
  }

  IconData _getStatusIcon(PaymentStatus? status) {
    if (status == null) return Icons.pending;
    return status.statusIcon;
  }

  String _getStatusTitle(PaymentStatus? status) {
    if (status == null) return 'Payment Initiated';
    switch (status.status) {
      case 'PENDING':
        return 'Payment Pending';
      case 'COMPLETED':
        return 'Payment Successful!';
      case 'FAILED':
        return 'Payment Failed';
      case 'CANCELLED':
        return 'Payment Cancelled';
      default:
        return 'Payment Status';
    }
  }

  String _getStatusMessage(PaymentStatus? status) {
    if (status == null) {
      return 'We are checking your payment status. This may take a few moments.';
    }
    switch (status.status) {
      case 'PENDING':
        return 'Your payment is being processed. Please wait while we confirm with M-Pesa...';
      case 'COMPLETED':
        return 'Your payment has been successfully processed and your loan balance has been updated. Thank you!';
      case 'FAILED':
        return status.description ?? 'The payment could not be completed. Please check your M-Pesa balance and try again.';
      case 'CANCELLED':
        return 'The payment was cancelled. You can try again when ready.';
      default:
        return 'Checking payment status...';
    }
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
          Flexible(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontFamily: 'Monospace',
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    // Clean up polling when screen is disposed
    ref.read(repaymentProvider.notifier).stopPolling();
    super.dispose();
  }
}