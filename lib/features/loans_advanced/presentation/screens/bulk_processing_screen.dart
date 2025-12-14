import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/loans_advanced/presentation/providers/provider_provider.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';
import 'package:loan_app/features/loans_advanced/data/models/provider_models.dart';

class BulkProcessingScreen extends ConsumerStatefulWidget {
  const BulkProcessingScreen({super.key});

  @override
  ConsumerState<BulkProcessingScreen> createState() => _BulkProcessingScreenState();
}

class _BulkProcessingScreenState extends ConsumerState<BulkProcessingScreen> {
  String _selectedBulkAction = 'APPROVE';
  double? _bulkProposedAmount;
  String? _bulkRejectionReason;
  final List<String> _selectedApplicationIds = [];

  @override
  void initState() {
    super.initState();
    // Load applications when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(providerProvider.notifier).loadApplications();
    });
  }

  void _processBulkAction() async {
    if (_selectedApplicationIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one application')),
      );
      return;
    }

    final request = BulkActionRequest(
      applicationIds: _selectedApplicationIds,
      action: _selectedBulkAction,
      proposedAmount: _bulkProposedAmount,
      rejectionReason: _bulkRejectionReason,
    );

    final success = await ref.read(providerProvider.notifier).processBulkAction(request);

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bulk ${_selectedBulkAction.toLowerCase()} completed successfully')),
      );
      setState(() {
        _selectedApplicationIds.clear();
      });
    }
  }

  void _toggleApplicationSelection(String applicationId, bool selected) {
    setState(() {
      if (selected) {
        _selectedApplicationIds.add(applicationId);
      } else {
        _selectedApplicationIds.remove(applicationId);
      }
    });
  }

  void _selectAllApplications(List<LoanApplication> applications) {
    setState(() {
      _selectedApplicationIds.clear();
      _selectedApplicationIds.addAll(applications.map((app) => app.id));
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedApplicationIds.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final providerState = ref.watch(providerProvider);
    final applications = providerState.applications;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bulk Processing'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Bulk Action Panel
          _buildBulkActionPanel(),

          // Selection Summary
          if (_selectedApplicationIds.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppTheme.primaryColor.withOpacity(0.1),
              child: Row(
                children: [
                  Text('${_selectedApplicationIds.length} applications selected'),
                  const Spacer(),
                  TextButton(
                    onPressed: _clearSelection,
                    child: const Text('Clear All'),
                  ),
                  const SizedBox(width: 8),
                  PrimaryButton(
                    onPressed: _processBulkAction,
                    text: 'Process Selected',
                    isSmall: true,
                  ),
                ],
              ),
            ),

          // Applications List
          Expanded(
            child: providerState.isLoading && applications.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : applications.isEmpty
                    ? const Center(child: Text('No applications found'))
                    : ListView.builder(
                        itemCount: applications.length,
                        itemBuilder: (context, index) {
                          final application = applications[index];
                          final isSelected = _selectedApplicationIds.contains(application.id);

                          return BulkApplicationListItem(
                            application: application,
                            isSelected: isSelected,
                            onSelectionChanged: (selected) {
                              _toggleApplicationSelection(application.id, selected);
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulkActionPanel() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bulk Action Settings',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            // Action Selection
            DropdownButtonFormField<String>(
              value: _selectedBulkAction,
              decoration: const InputDecoration(
                labelText: 'Action to Perform',
                border: OutlineInputBorder(),
              ),
              onChanged: (String? newValue) {
                setState(() {
                  _selectedBulkAction = newValue!;
                  _bulkProposedAmount = null;
                  _bulkRejectionReason = null;
                });
              },
              items: const [
                DropdownMenuItem(value: 'APPROVE', child: Text('Approve All Selected')),
                DropdownMenuItem(value: 'REJECT', child: Text('Reject All Selected')),
                DropdownMenuItem(value: 'AMEND', child: Text('Amend All Selected')),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Conditional Fields
            if (_selectedBulkAction == 'AMEND') ...[
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Proposed Amount for All (KSh)',
                  hintText: 'Enter new amount for all selected applications',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  _bulkProposedAmount = double.tryParse(value);
                },
              ),
              const SizedBox(height: 12),
            ],
            
            if (_selectedBulkAction == 'REJECT') ...[
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Rejection Reason for All',
                  hintText: 'This reason will apply to all selected applications',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                onChanged: (value) {
                  _bulkRejectionReason = value;
                },
              ),
              const SizedBox(height: 12),
            ],
            
            
            if (_selectedApplicationIds.isNotEmpty) ...[
              const Divider(),
              const SizedBox(height: 12),
              Text(
                'Summary:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(height: 8),
              Text('• $_selectedBulkAction ${_selectedApplicationIds.length} applications'),
              if (_selectedBulkAction == 'AMEND' && _bulkProposedAmount != null)
                Text('• New amount: KSh ${_bulkProposedAmount!.toStringAsFixed(0)}'),
            ],
          ],
        ),
      ),
    );
  }
}

class BulkApplicationListItem extends StatelessWidget {
  final LoanApplication application;
  final bool isSelected;
  final Function(bool) onSelectionChanged;

  const BulkApplicationListItem({
    super.key,
    required this.application,
    required this.isSelected,
    required this.onSelectionChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Checkbox(
          value: isSelected,
          onChanged: (value) => onSelectionChanged(value ?? false),
        ),
        title: Text('KSh ${application.amount.toStringAsFixed(0)}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(application.purpose),
            Text('${application.term} months • ${application.formattedDate}'),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: application.statusColor.withOpacity(0.2),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            application.statusDisplay,
            style: TextStyle(
              color: application.statusColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        onTap: () => onSelectionChanged(!isSelected),
      ),
    );
  }
}