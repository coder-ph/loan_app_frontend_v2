import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/features/loans_advanced/data/models/disbursement_models.dart';
import 'package:loan_app/features/loans_advanced/presentation/providers/disbursement_provider.dart';

class DisbursementHistoryScreen extends ConsumerStatefulWidget {
  const DisbursementHistoryScreen({super.key});

  @override
  ConsumerState<DisbursementHistoryScreen> createState() => _DisbursementHistoryScreenState();
}

class _DisbursementHistoryScreenState extends ConsumerState<DisbursementHistoryScreen> {
  String _selectedFilter = 'ALL';
  final List<String> _filterOptions = ['ALL', 'PENDING', 'COMPLETED', 'FAILED', 'CANCELLED'];
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(disbursementProvider.notifier).loadDisbursements(
        status: _selectedFilter == 'ALL' ? null : _selectedFilter,
      );
    });

    _scrollController.addListener(_scrollListener);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
      _loadMoreDisbursements();
    }
  }

  void _loadMoreDisbursements() {
    final disbursementState = ref.read(disbursementProvider);
    if (!_isLoadingMore && disbursementState.hasMoreDisbursements) {
      setState(() {
        _isLoadingMore = true;
      });
      
      ref.read(disbursementProvider.notifier).loadDisbursements(
        page: disbursementState.currentDisbursementsPage + 1,
        status: _selectedFilter == 'ALL' ? null : _selectedFilter,
      ).then((_) {
        setState(() {
          _isLoadingMore = false;
        });
      });
    }
  }

  void _loadDisbursements() {
    ref.read(disbursementProvider.notifier).loadDisbursements(
      status: _selectedFilter == 'ALL' ? null : _selectedFilter,
    );
  }

  void _showDisbursementDetails(DisbursementResponse disbursement) {
    showDialog(
      context: context,
      builder: (context) => DisbursementDetailsDialog(disbursement: disbursement),
    );
  }

  void _retryDisbursement(String disbursementId) async {
    final success = await ref.read(disbursementProvider.notifier).retryFailedDisbursement(disbursementId);
    
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Disbursement retry initiated')),
      );
    }
  }

  void _cancelDisbursement(String disbursementId) async {
    final success = await ref.read(disbursementProvider.notifier).cancelDisbursement(disbursementId);
    
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Disbursement cancelled')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final disbursementState = ref.watch(disbursementProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Disbursement History'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDisbursements,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Section
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey.shade50,
            child: Row(
              children: [
                const Text('Filter:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _selectedFilter,
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedFilter = newValue!;
                    });
                    _loadDisbursements();
                  },
                  items: _filterOptions.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                ),
                const Spacer(),
                Text('${disbursementState.disbursements.length} disbursements'),
              ],
            ),
          ),

          // Disbursements List
          Expanded(
            child: disbursementState.isLoading && disbursementState.disbursements.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : disbursementState.disbursements.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: () async {
                          await ref.read(disbursementProvider.notifier).loadDisbursements(
                            status: _selectedFilter == 'ALL' ? null : _selectedFilter,
                          );
                        },
                        child: ListView.builder(
                          controller: _scrollController,
                          itemCount: disbursementState.disbursements.length + (_isLoadingMore ? 1 : 0) + (disbursementState.hasMoreDisbursements ? 0 : 1),
                          itemBuilder: (context, index) {
                            if (index == disbursementState.disbursements.length) {
                              if (_isLoadingMore) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(16.0),
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              if (!disbursementState.hasMoreDisbursements && disbursementState.disbursements.isNotEmpty) {
                                return const Padding(
                                  padding: EdgeInsets.all(16.0),
                                  child: Center(
                                    child: Text(
                                      'No more disbursements',
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            }
                            
                            final disbursement = disbursementState.disbursements[index];

                            return DisbursementListItem(
                              disbursement: disbursement,
                              onTap: () => _showDisbursementDetails(disbursement),
                              onRetry: disbursement.status == 'FAILED' 
                                  ? () => _retryDisbursement(disbursement.id)
                                  : null,
                              onCancel: disbursement.status == 'PENDING' 
                                  ? () => _cancelDisbursement(disbursement.id)
                                  : null,
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history_outlined,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No Disbursements Found',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.grey.shade600,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            _getEmptyStateMessage(),
            style: TextStyle(color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  String _getEmptyStateMessage() {
    switch (_selectedFilter) {
      case 'PENDING':
        return 'No pending disbursements at the moment.';
      case 'COMPLETED':
        return 'No completed disbursements found.';
      case 'FAILED':
        return 'No failed disbursements found.';
      case 'CANCELLED':
        return 'No cancelled disbursements found.';
      default:
        return 'No disbursement history found.';
    }
  }
}

class DisbursementListItem extends StatelessWidget {
  final DisbursementResponse disbursement;
  final VoidCallback onTap;
  final VoidCallback? onRetry;
  final VoidCallback? onCancel;

  const DisbursementListItem({
    super.key,
    required this.disbursement,
    required this.onTap,
    this.onRetry,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: disbursement.statusColor.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            disbursement.statusIcon,
            color: disbursement.statusColor,
            size: 20,
          ),
        ),
        title: Text(disbursement.formattedAmount),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('To: ${disbursement.recipientName}'),
            Text('${disbursement.formattedInitiatedDate} • ${disbursement.disbursementMethod}'),
            if (disbursement.mpesaCode != null)
              Text('M-Pesa: ${disbursement.mpesaCode}'),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: disbursement.statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                disbursement.statusDisplay,
                style: TextStyle(
                  color: disbursement.statusColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (onRetry != null || onCancel != null) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onRetry != null)
                    IconButton(
                      icon: const Icon(Icons.refresh, size: 18),
                      onPressed: onRetry,
                      tooltip: 'Retry',
                    ),
                  if (onCancel != null)
                    IconButton(
                      icon: const Icon(Icons.cancel, size: 18),
                      onPressed: onCancel,
                      tooltip: 'Cancel',
                    ),
                ],
              ),
            ],
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

class DisbursementDetailsDialog extends StatelessWidget {
  final DisbursementResponse disbursement;

  const DisbursementDetailsDialog({super.key, required this.disbursement});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Disbursement Details'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDetailRow('Amount', disbursement.formattedAmount),
            _buildDetailRow('Recipient', disbursement.recipientName),
            _buildDetailRow('Phone', disbursement.recipientPhone),
            _buildDetailRow('Method', disbursement.disbursementMethod),
            _buildDetailRow('Status', disbursement.statusDisplay),
            _buildDetailRow('Initiated', disbursement.formattedInitiatedDate),
            if (disbursement.completedAt != null)
              _buildDetailRow('Completed', disbursement.formattedCompletedDate),
            if (disbursement.mpesaCode != null)
              _buildDetailRow('M-Pesa Code', disbursement.mpesaCode!),
            if (disbursement.transactionReference != null)
              _buildDetailRow('Reference', disbursement.transactionReference!),
            if (disbursement.failureReason != null)
              _buildDetailRow('Failure Reason', disbursement.failureReason!),
            _buildDetailRow('Initiated By', disbursement.initiatedBy),
            _buildDetailRow('Loan ID', disbursement.loanId.substring(0, 8)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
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