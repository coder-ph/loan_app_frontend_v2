import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/loans_advanced/presentation/providers/provider_provider.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';
import 'package:loan_app/features/loans_advanced/data/models/provider_models.dart';

class ApplicationReviewScreen extends ConsumerStatefulWidget {
  final String applicationId;

  const ApplicationReviewScreen({super.key, required this.applicationId});

  @override
  ConsumerState<ApplicationReviewScreen> createState() => _ApplicationReviewScreenState();
}

class _ApplicationReviewScreenState extends ConsumerState<ApplicationReviewScreen> {
  final TextEditingController _commentController = TextEditingController();
  String _selectedAction = 'APPROVE';
  double? _proposedAmount;
  String? _rejectionReason;
  String? _requestedInfo;

  @override
  void initState() {
    super.initState();
    _loadApplicationDetails();
  }

  void _loadApplicationDetails() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(providerProvider.notifier).loadApplicationDetail(widget.applicationId);
    });
  }

  void _submitReview() async {
    if (_selectedAction.isEmpty) return;

    final success = await ref.read(providerProvider.notifier).reviewApplication(
      applicationId: widget.applicationId,
      action: _selectedAction,
      proposedAmount: _proposedAmount,
      rejectionReason: _rejectionReason,
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Application ${_selectedAction.toLowerCase()} successfully'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  void _addComment() async {
    final comment = _commentController.text.trim();
    if (comment.isEmpty) return;

    final success = await ref.read(providerProvider.notifier).addApplicationComment(
      applicationId: widget.applicationId,
      comment: comment,
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comment added successfully'),
          backgroundColor: Colors.green,
        ),
      );
      _commentController.clear();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to add comment'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showApplicationHistory() {
    final applicationDetail = ref.read(providerProvider.notifier).currentApplicationDetail;
    final history = applicationDetail?.history ?? [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return ApplicationHistoryBottomSheet(history: history);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final providerState = ref.watch(providerProvider);
    final applicationDetail = ref.read(providerProvider.notifier).currentApplicationDetail;
    final application = applicationDetail?.application;
    final applicantInfo = applicationDetail?.applicantInfo;
    final comments = applicationDetail?.comments ?? [];

    if (providerState.isLoading && application == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Review Application')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (application == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Review Application')),
        body: const Center(
          child: Text('Application not found'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review Application'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: _showApplicationHistory,
            tooltip: 'Application History',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Application Summary Card
            _buildApplicationSummary(application),
            
            const SizedBox(height: 24),
            
            // Applicant Information
            _buildApplicantInfo(applicantInfo, applicationDetail), 
            
            const SizedBox(height: 24),
            
            // Review Actions
            _buildReviewActions(),
            
            const SizedBox(height: 24),
            
            // Comments Section
            _buildCommentsSection(comments),
          ],
        ),
      ),
    );
  }

  Widget _buildApplicationSummary(LoanApplication application) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Application Summary',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: application.statusColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    application.statusDisplay,
                    style: TextStyle(
                      color: application.statusColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildDetailRow('Loan Amount', 'KSh ${application.amount.toStringAsFixed(0)}'),
            _buildDetailRow('Loan Term', '${application.term} months'),
            _buildDetailRow('Purpose', application.purpose),
            _buildDetailRow('Applied Date', application.formattedDate),
            _buildDetailRow('Application ID', application.id.substring(0, 8)),
          ],
        ),
      ),
    );
  }

  
  Widget _buildApplicantInfo(Map<String, dynamic>? applicantInfo, ApplicationDetail? applicationDetail) {
    final name = applicantInfo?['name'] ?? applicationDetail?.application.applicantName ?? 'Loading...';
    final email = applicantInfo?['email'] ?? applicationDetail?.application.applicantEmail ?? 'Loading...';
    final phone = applicantInfo?['phone'] ?? 'Loading...';
    final memberSince = applicantInfo?['memberSince'] ?? 'Loading...';
    final previousLoans = applicantInfo?['previousLoans'] ?? 0;
    final totalBorrowed = applicantInfo?['totalBorrowed'] ?? 0;
    final repaymentRate = applicantInfo?['repaymentRate'] ?? 0;

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Applicant Information',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildDetailRow('Name', name),
            _buildDetailRow('Email', email),
            _buildDetailRow('Phone', phone),
            _buildDetailRow('Member Since', memberSince),
            _buildDetailRow('Previous Loans', '$previousLoans loans (KSh ${totalBorrowed.toStringAsFixed(0)} total)'),
            _buildDetailRow('Repayment Rate', '${repaymentRate.toStringAsFixed(1)}%'),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewActions() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Review Actions',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            
            // Action Selection
            const Text('Select Action:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedAction,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Choose action',
              ),
              onChanged: (String? newValue) {
                setState(() {
                  _selectedAction = newValue!;
                  _proposedAmount = null;
                  _rejectionReason = null;
                  _requestedInfo = null;
                });
              },
              items: const [
                DropdownMenuItem(value: 'APPROVE', child: Text('Approve Application')),
                DropdownMenuItem(value: 'REJECT', child: Text('Reject Application')),
                DropdownMenuItem(value: 'AMEND', child: Text('Amend Application')),
                DropdownMenuItem(value: 'REQUEST_INFO', child: Text('Request More Information')),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Conditional Fields
            if (_selectedAction == 'AMEND') ...[
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Proposed Amount (KSh)',
                  hintText: 'Enter new loan amount',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  _proposedAmount = double.tryParse(value);
                },
              ),
              const SizedBox(height: 12),
            ],
            
            if (_selectedAction == 'REJECT') ...[
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Rejection Reason',
                  hintText: 'Explain why the application is being rejected',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                onChanged: (value) {
                  _rejectionReason = value;
                },
              ),
              const SizedBox(height: 12),
            ],
            
            if (_selectedAction == 'REQUEST_INFO') ...[
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Information Required',
                  hintText: 'Specify what additional information is needed',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                onChanged: (value) {
                  _requestedInfo = value;
                },
              ),
              const SizedBox(height: 12),
            ],
            
            const SizedBox(height: 16),
            
            // Submit Button
            PrimaryButton(
              onPressed: _submitReview,
              text: 'Submit Review',
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommentsSection(List<ApplicationComment> comments) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Internal Comments',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            
            // Comment Input
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: const InputDecoration(
                      hintText: 'Add an internal comment...',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _addComment,
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Comments List
            if (comments.isNotEmpty) ...[
              Text(
                'Previous Comments (${comments.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              ...comments.map((comment) => _buildCommentItem(comment)).toList(),
            ] else ...[
              const Center(
                child: Text(
                  'No comments yet',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCommentItem(ApplicationComment comment) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                comment.authorName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              Text(
                comment.formattedTime,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(comment.comment),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class ApplicationHistoryBottomSheet extends StatelessWidget {
  final List<ApplicationHistory> history;

  const ApplicationHistoryBottomSheet({super.key, required this.history});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      height: MediaQuery.of(context).size.height * 0.8,
      child: Column(
        children: [
          Text(
            'Application History',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: history.isEmpty
                ? const Center(
                    child: Text(
                      'No history available',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: history.length,
                    itemBuilder: (context, index) {
                      final item = history[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  item.actionDisplay,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  item.formattedTime,
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            if (item.performedBy.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                'By: ${item.performedBy}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                            if (item.notes != null && item.notes!.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(item.notes!),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            onPressed: () => Navigator.of(context).pop(),
            text: 'Close',
            isFullWidth: true,
          ),
        ],
      ),
    );
  }
}