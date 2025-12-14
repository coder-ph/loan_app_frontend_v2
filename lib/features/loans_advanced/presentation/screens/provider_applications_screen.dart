import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/loans_advanced/presentation/providers/provider_provider.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';
import 'package:loan_app/features/loans_advanced/data/models/provider_models.dart';

class ProviderApplicationsScreen extends ConsumerStatefulWidget {
  const ProviderApplicationsScreen({super.key});

  @override
  ConsumerState<ProviderApplicationsScreen> createState() => _ProviderApplicationsScreenState();
}

class _ProviderApplicationsScreenState extends ConsumerState<ProviderApplicationsScreen> {
  String _selectedFilter = 'ALL';
  final List<String> _filterOptions = ['ALL', 'PENDING', 'APPROVED', 'REJECTED', 'AMENDED'];
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(providerProvider.notifier).loadApplications(status: _selectedFilter == 'ALL' ? null : _selectedFilter);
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
      _loadMoreApplications();
    }
  }

  void _loadMoreApplications() {
    final providerState = ref.read(providerProvider);
    if (!_isLoadingMore && providerState.hasMoreApplications) {
      setState(() {
        _isLoadingMore = true;
      });
      
      ref.read(providerProvider.notifier).loadApplications(
        page: providerState.currentApplicationsPage + 1,
        status: _selectedFilter == 'ALL' ? null : _selectedFilter,
      ).then((_) {
        setState(() {
          _isLoadingMore = false;
        });
      });
    }
  }

  void _loadApplications() {
    ref.read(providerProvider.notifier).loadApplications(
      status: _selectedFilter == 'ALL' ? null : _selectedFilter,
    );
  }

  void _showApplicationDetails(LoanApplication application) {
    context.push('/provider/review/${application.id}');
  }

  void _showBulkActions() {
    final selectedCount = ref.read(providerProvider).selectedApplications.length;
    if (selectedCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select applications first')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => BulkActionsDialog(selectedCount: selectedCount),
    );
  }

  void _navigateToBulkProcessing() {
    context.push('/provider/bulk-processing');
  }

  void _selectAllApplications() {
    ref.read(providerProvider.notifier).selectAllApplications();
  }

  void _clearSelection() {
    ref.read(providerProvider.notifier).clearSelection();
  }

  @override
  Widget build(BuildContext context) {
    final providerState = ref.watch(providerProvider);
    final selectedCount = providerState.selectedApplications.length;
    final totalApplications = providerState.applications.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Loan Applications'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          if (selectedCount > 0) ...[
            IconButton(
              icon: Badge(
                label: Text(selectedCount.toString()),
                child: const Icon(Icons.checklist),
              ),
              onPressed: _showBulkActions,
              tooltip: 'Bulk Actions',
            ),
          ],
          IconButton(
            icon: const Icon(Icons.playlist_add_check),
            onPressed: _navigateToBulkProcessing,
            tooltip: 'Bulk Processing',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadApplications,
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
                    _loadApplications();
                  },
                  items: _filterOptions.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                ),
                const Spacer(),
                Text('$totalApplications applications'),
              ],
            ),
          ),

          // Bulk Actions Bar
          if (selectedCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppTheme.primaryColor.withOpacity(0.1),
              child: Row(
                children: [
                  Text(
                    '$selectedCount selected',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _clearSelection,
                    child: const Text('Clear'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _selectAllApplications,
                    child: const Text('Select All'),
                  ),
                  const SizedBox(width: 8),
                  PrimaryButton(
                    onPressed: _showBulkActions,
                    text: 'Bulk Actions',
                    isSmall: true,
                  ),
                ],
              ),
            ),

          // Applications List
          Expanded(
            child: providerState.isLoading && providerState.applications.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : providerState.applications.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: () async {
                          await ref.read(providerProvider.notifier).loadApplications(
                            status: _selectedFilter == 'ALL' ? null : _selectedFilter,
                          );
                        },
                        child: ListView.builder(
                          controller: _scrollController,
                          itemCount: providerState.applications.length + (_isLoadingMore ? 1 : 0) + (providerState.hasMoreApplications ? 0 : 1),
                          itemBuilder: (context, index) {
                            if (index == providerState.applications.length) {
                              if (_isLoadingMore) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(16.0),
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              if (!providerState.hasMoreApplications && providerState.applications.isNotEmpty) {
                                return const Padding(
                                  padding: EdgeInsets.all(16.0),
                                  child: Center(
                                    child: Text(
                                      'No more applications',
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            }
                            
                            final application = providerState.applications[index];
                            final isSelected = providerState.selectedApplications.contains(application.id);

                            return ApplicationListItem(
                              application: application,
                              isSelected: isSelected,
                              onTap: () => _showApplicationDetails(application),
                              onSelectionChange: (selected) {
                                ref.read(providerProvider.notifier).toggleApplicationSelection(application.id);
                              },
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
            Icons.description_outlined,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No Applications Found',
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
          const SizedBox(height: 16),
          if (_selectedFilter != 'ALL')
            PrimaryButton(
              onPressed: () {
                setState(() {
                  _selectedFilter = 'ALL';
                });
                _loadApplications();
              },
              text: 'View All Applications',
              isSmall: true,
            ),
        ],
      ),
    );
  }

  String _getEmptyStateMessage() {
    switch (_selectedFilter) {
      case 'PENDING':
        return 'No pending applications at the moment.';
      case 'APPROVED':
        return 'No approved applications found.';
      case 'REJECTED':
        return 'No rejected applications found.';
      case 'AMENDED':
        return 'No amended applications found.';
      default:
        return 'No applications found. Applications will appear here when users apply for loans.';
    }
  }
}

class ApplicationListItem extends StatelessWidget {
  final LoanApplication application;
  final bool isSelected;
  final VoidCallback onTap;
  final Function(bool) onSelectionChange;

  const ApplicationListItem({
    super.key,
    required this.application,
    required this.isSelected,
    required this.onTap,
    required this.onSelectionChange,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Checkbox(
          value: isSelected,
          onChanged: (value) => onSelectionChange(value ?? false),
        ),
        title: Row(
          children: [
            Text(
              'KSh ${application.amount.toStringAsFixed(0)}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              application.statusIcon,
              color: application.statusColor,
              size: 16,
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              application.purpose,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  '${application.term} months',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  application.formattedDate,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: application.statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            application.statusDisplay,
            style: TextStyle(
              color: application.statusColor,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}

class BulkActionsDialog extends ConsumerStatefulWidget {
  final int selectedCount;

  const BulkActionsDialog({super.key, required this.selectedCount});

  @override
  ConsumerState<BulkActionsDialog> createState() => _BulkActionsDialogState();
}

class _BulkActionsDialogState extends ConsumerState<BulkActionsDialog> {
  String _selectedAction = 'APPROVE';
  double? _proposedAmount;
  String? _rejectionReason;

  void _processBulkAction() async {
    final selectedApplications = ref.read(providerProvider).selectedApplications;
    
    if (selectedApplications.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No applications selected')),
      );
      return;
    }

    final request = BulkActionRequest(
      applicationIds: selectedApplications,
      action: _selectedAction,
      proposedAmount: _proposedAmount,
      rejectionReason: _rejectionReason,
    );

    final success = await ref.read(providerProvider.notifier).processBulkAction(request);

    if (success && mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bulk ${_selectedAction.toLowerCase()} completed successfully')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Bulk Actions'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.selectedCount} applications selected',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            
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
                });
              },
              items: const [
                DropdownMenuItem(value: 'APPROVE', child: Text('Approve Selected')),
                DropdownMenuItem(value: 'REJECT', child: Text('Reject Selected')),
                DropdownMenuItem(value: 'AMEND', child: Text('Amend Selected')),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Conditional Fields
            if (_selectedAction == 'AMEND') ...[
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Proposed Amount (KSh)',
                  hintText: 'Enter new amount for all selected',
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
                  hintText: 'This reason will apply to all selected applications',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                onChanged: (value) {
                  _rejectionReason = value;
                },
              ),
              const SizedBox(height: 12),
            ],
            
            // Warning Message
            Container(
              margin: const EdgeInsets.only(top: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning, color: Colors.orange.shade600, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This action will affect all ${widget.selectedCount} selected applications.',
                      style: TextStyle(
                        color: Colors.orange.shade800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        PrimaryButton(
          onPressed: _processBulkAction,
          text: 'Process ${widget.selectedCount} Applications',
        ),
      ],
    );
  }
}


