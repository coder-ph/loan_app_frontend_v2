import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/loans/data/models/application_history_models.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';

class ApplicationDetailsScreen extends StatelessWidget {
  final LoanApplication application;

  const ApplicationDetailsScreen({
    super.key,
    required this.application,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Application Details'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Card
            Card(
              color: application.statusColor.withOpacity(0.1),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      application.statusIcon,
                      color: application.statusColor,
                      size: 32,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            application.statusDisplay,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: application.statusColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            application.detailedStatus,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Application Details
            Text(
              'Application Details',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            _buildDetailRow('Application ID', application.id),
            _buildDetailRow('Amount', application.formattedAmount),
            _buildDetailRow('Term', application.formattedTerm),
            _buildDetailRow('Purpose', application.purpose),
            _buildDetailRow('Applied Date', application.formattedDate),
            _buildDetailRow('Last Updated', '${application.updatedAt.day}/${application.updatedAt.month}/${application.updatedAt.year}'),

            // Proposed Amount (if amended)
            if (application.proposedAmount != null) ...[
              const SizedBox(height: 8),
              _buildDetailRow(
                'Proposed Amount',
                'KSh ${application.proposedAmount!.toStringAsFixed(0)}',
                isHighlighted: true,
              ),
            ],

            const SizedBox(height: 32),

            // Action Buttons
            if (application.status == 'PENDING') ...[
              PrimaryButton(
                text: 'Withdraw Application',
                onPressed: () => _showWithdrawDialog(context),
                // backgroundColor: Colors.red,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  // TODO: Implement edit functionality if needed
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Edit functionality coming soon'),
                    ),
                  );
                },
                child: const Text('Edit Application'),
              ),
            ],

            if (application.status == 'AMENDED') ...[
              PrimaryButton(
                text: 'Accept Amendment',
                onPressed: () => _showAcceptAmendmentDialog(context),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => _showRejectAmendmentDialog(context),
                child: const Text('Reject Amendment'),
              ),
            ],

            if (application.status == 'APPROVED') ...[
              PrimaryButton(
                text: 'View Loan Details',
                onPressed: () {
                  // TODO: Navigate to loan details
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Loan details coming soon'),
                    ),
                  );
                },
              ),
            ],

            const SizedBox(height: 32),

            // Timeline
            Text(
              'Application Timeline',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            _buildTimelineItem(
              'Application Submitted',
              application.createdAt,
              isCompleted: true,
            ),
            _buildTimelineItem(
              'Under Review',
              application.createdAt.add(const Duration(hours: 1)),
              isCompleted: application.status != 'PENDING',
            ),
            if (application.status == 'APPROVED') ...[
              _buildTimelineItem(
                'Approved',
                application.updatedAt,
                isCompleted: true,
                isCurrent: true,
              ),
            ],
            if (application.status == 'REJECTED') ...[
              _buildTimelineItem(
                'Rejected',
                application.updatedAt,
                isCompleted: true,
                isCurrent: true,
              ),
            ],
            if (application.status == 'AMENDED') ...[
              _buildTimelineItem(
                'Amended',
                application.updatedAt,
                isCompleted: true,
                isCurrent: true,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isHighlighted = false}) {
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
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
                color: isHighlighted ? AppTheme.primaryColor : Colors.black,
                fontSize: isHighlighted ? 16 : 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem(String title, DateTime date, 
      {bool isCompleted = false, bool isCurrent = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted ? AppTheme.primaryColor : Colors.grey.shade300,
                  border: isCurrent ? Border.all(color: AppTheme.primaryColor, width: 3) : null,
                ),
              ),
              if (isCompleted)
                Container(
                  width: 2,
                  height: 40,
                  color: AppTheme.primaryColor,
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: isCompleted ? Colors.black : Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showWithdrawDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Withdraw Application'),
        content: const Text(
          'Are you sure you want to withdraw this application? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              // TODO: Implement withdraw functionality
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Application withdrawal feature coming soon'),
                ),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Withdraw'),
          ),
        ],
      ),
    );
  }

  void _showAcceptAmendmentDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Accept Amendment'),
        content: Text(
          'Do you accept the amended loan amount of KSh ${application.proposedAmount!.toStringAsFixed(0)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              // TODO: Implement accept amendment functionality
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Amendment acceptance feature coming soon'),
                ),
              );
            },
            child: const Text('Accept'),
          ),
        ],
      ),
    );
  }

  void _showRejectAmendmentDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Amendment'),
        content: const Text(
          'Are you sure you want to reject the amended loan amount? '
          'Your loan will be cancelled.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              // TODO: Implement reject amendment functionality
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Amendment rejection feature coming soon'),
                ),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }
}