import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/loans/data/models/loan_application_models.dart';
import 'package:share_plus/share_plus.dart'; 
import 'package:path_provider/path_provider.dart'; 
import 'dart:io'; 
import 'package:loan_app/core/services/pdf_export_service.dart';
import 'package:loan_app/features/admin/presentation/providers/admin_loan_applications_provider.dart';
import 'package:loan_app/features/admin/presentation/providers/admin_wallet_provider.dart';

class LoanApplicationsScreen extends ConsumerStatefulWidget {
  const LoanApplicationsScreen({super.key});

  @override
  ConsumerState<LoanApplicationsScreen> createState() => _LoanApplicationsScreenState();
}

class _LoanApplicationsScreenState extends ConsumerState<LoanApplicationsScreen> {
  String _selectedStatus = 'PENDING';
  final List<String> _statusFilters = ['PENDING', 'APPROVED', 'REJECTED', 'AMENDED'];
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(adminLoanApplicationsProvider.notifier).loadApplications(status: 'PENDING');
    });
  }

  Future<void> _exportApplications() async {
    setState(() {
      _isExporting = true;
    });

    try {
      final applicationsState = ref.read(adminLoanApplicationsProvider);
      final applications = applicationsState.applications;

      if (applications.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No applications to export')),
        );
        return;
      }

      final exportFormat = await _showExportFormatDialog();
      if (exportFormat == null) return;

      switch (exportFormat) {
        case 'csv':
          await _exportToCSV(applications);
          break;
        case 'json':
          await _exportToJSON(applications);
          break;
        case 'pdf':
          await _exportToPDF(applications);
          break;
      }

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isExporting = false;
      });
    }
  }

  Future<String?> _showExportFormatDialog() {
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Format'),
        content: const Text('Choose the format for exporting applications:'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('csv'),
            child: const Text('CSV'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('json'),
            child: const Text('JSON'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('pdf'),
            child: const Text('PDF'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportToCSV(List<LoanApplication> applications) async {
    final csvData = StringBuffer();
    
    csvData.writeln('Application ID,Applicant Name,Amount,Term (Months),Purpose,Status,Applied Date,Updated Date');
    
    for (final app in applications) {
      csvData.writeln('"${app.id}","${app.applicantName ?? 'N/A'}","${app.amount}","${app.term}","${_escapeCSV(app.purpose)}","${app.status}","${app.createdAt.toIso8601String()}","${app.updatedAt.toIso8601String()}"');
    }

    await _shareFile(csvData.toString(), 'loan_applications.csv', 'text/csv');
  }

  Future<void> _exportToJSON(List<LoanApplication> applications) async {
    final jsonData = {
      'exportedAt': DateTime.now().toIso8601String(),
      'totalApplications': applications.length,
      'applications': applications.map((app) => app.toJson()).toList(),
    };

    final jsonString = JsonEncoder.withIndent('  ').convert(jsonData);
    await _shareFile(jsonString, 'loan_applications.json', 'application/json');
  }

  Future<void> _exportToPDF(List<LoanApplication> applications) async {
    try {
      final pdfFile = await PDFExportService.generateLoanApplicationsPDF(
        applications,
        filterStatus: _selectedStatus != 'PENDING' ? _selectedStatus : null,
      );
      
      await Share.shareXFiles(
        [XFile(pdfFile.path, mimeType: 'application/pdf')],
        subject: 'Loan Applications Export - PDF',
        text: 'Exported loan applications from LoanApp',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Applications exported as PDF'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF export failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
      
      await _exportToPDFFallback(applications);
    }
  }

  Future<void> _exportToPDFFallback(List<LoanApplication> applications) async {
    final pdfContent = StringBuffer();
    pdfContent.writeln('LOAN APPLICATIONS REPORT');
    pdfContent.writeln('Generated: ${DateTime.now().toString()}');
    pdfContent.writeln('Total Applications: ${applications.length}');
    if (_selectedStatus != 'PENDING') {
      pdfContent.writeln('Filter: $_selectedStatus');
    }
    pdfContent.writeln('=' * 50);
    pdfContent.writeln();
    
    for (final app in applications) {
      pdfContent.writeln('Application ID: ${app.id}');
      pdfContent.writeln('Applicant: ${app.applicantName ?? 'N/A'}');
      pdfContent.writeln('Amount: KSh ${app.amount.toStringAsFixed(0)}');
      pdfContent.writeln('Term: ${app.term} months');
      pdfContent.writeln('Purpose: ${app.purpose}');
      pdfContent.writeln('Status: ${app.statusDisplay}');
      pdfContent.writeln('Applied: ${app.formattedDate}');
      if (app.proposedAmount != null) {
        pdfContent.writeln('Proposed Amount: KSh ${app.proposedAmount!.toStringAsFixed(0)}');
      }
      if (app.rejectionReason != null) {
        pdfContent.writeln('Rejection Reason: ${app.rejectionReason}');
      }
      pdfContent.writeln('-' * 30);
    }

    await _shareFile(pdfContent.toString(), 'loan_applications.txt', 'text/plain');
  }

  Future<void> _shareFile(String content, String fileName, String mimeType) async {
    try {
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/$fileName');
      await file.writeAsString(content);

      await Share.shareXFiles(
        [XFile(file.path, mimeType: mimeType)],
        subject: 'Loan Applications Export',
        text: 'Exported loan applications from LoanApp',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Applications exported as $fileName'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      await Share.share(
        content,
        subject: 'Loan Applications Export - $fileName',
      );
    }
  }

  String _escapeCSV(String text) {
    return text.replaceAll('"', '""').replaceAll('\n', ' ').replaceAll('\r', ' ');
  }

  Future<void> _exportFilteredApplications() async {
    final applicationsState = ref.read(adminLoanApplicationsProvider);
    final allApplications = applicationsState.applications;
    
    final filteredApplications = _selectedStatus == 'PENDING' 
        ? allApplications
        : allApplications.where((app) => app.status == _selectedStatus).toList();

    if (filteredApplications.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No $_selectedStatus applications to export'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final exportFormat = await _showExportFormatDialog();
    if (exportFormat == null) return;

    setState(() {
      _isExporting = true;
    });

    try {
      switch (exportFormat) {
        case 'csv':
          await _exportToCSV(filteredApplications);
          break;
        case 'json':
          await _exportToJSON(filteredApplications);
          break;
        case 'pdf':
          await _exportToPDF(filteredApplications);
          break;
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isExporting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final applicationsState = ref.watch(adminLoanApplicationsProvider);
    
    final filteredApplications = applicationsState.applications
        .where((app) => _selectedStatus == 'PENDING' || app.status == _selectedStatus)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Loan Applications'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(adminLoanApplicationsProvider.notifier).loadApplications();
            },
            tooltip: 'Refresh',
          ),
          _isExporting
              ? const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : PopupMenuButton<String>(
                  icon: const Icon(Icons.download),
                  tooltip: 'Export Applications',
                  onSelected: (value) {
                    if (value == 'all') {
                      _exportApplications();
                    } else if (value == 'filtered') {
                      _exportFilteredApplications();
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'all',
                      child: Row(
                        children: [
                          Icon(Icons.download, size: 20),
                          SizedBox(width: 8),
                          Text('Export All Applications'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'filtered',
                      child: Row(
                        children: [
                          Icon(Icons.filter_alt, size: 20),
                          SizedBox(width: 8),
                          Text('Export Filtered Applications'),
                        ],
                      ),
                    ),
                  ],
                ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _statusFilters.map((status) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(_getStatusDisplay(status)),
                      selected: _selectedStatus == status,
                      onSelected: (selected) {
                        setState(() {
                          _selectedStatus = status;
                        });
                         ref.read(adminLoanApplicationsProvider.notifier).loadApplications(status: status);
                      },
                      backgroundColor: Colors.grey.shade200,
                      selectedColor: _getStatusColor(status).withOpacity(0.2),
                      checkmarkColor: _getStatusColor(status),
                      labelStyle: TextStyle(
                        color: _selectedStatus == status ? _getStatusColor(status) : Colors.black,
                        fontWeight: _selectedStatus == status ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          if (_selectedStatus != 'PENDING') ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade100),
              ),
              child: Row(
                children: [
                  Icon(Icons.info, color: Colors.blue.shade600, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Showing $_selectedStatus applications only (${filteredApplications.length} found)',
                      style: TextStyle(
                        color: Colors.blue.shade800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],

          if (applicationsState.isLoading) ...[
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          ]
          else if (filteredApplications.isEmpty) ...[
          Expanded(
            child: Center(  
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,  
                crossAxisAlignment: CrossAxisAlignment.center, 
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _selectedStatus == 'PENDING' 
                        ? 'No applications found'
                        : 'No $_selectedStatus applications',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _selectedStatus == 'PENDING'
                        ? 'All loan applications will appear here'
                        : 'No applications with $_selectedStatus status',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ]
          else ...[
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  await ref.read(adminLoanApplicationsProvider.notifier).loadApplications();
                },
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filteredApplications.length,
                  itemBuilder: (context, index) {
                    final application = filteredApplications[index];
                    return _buildApplicationCard(context, application);
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildApplicationCard(BuildContext context, LoanApplication application) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        application.applicantName ?? 'Applicant: ${application.userId.substring(0, 8)}...',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Applied: ${application.formattedDate}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: application.statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: application.statusColor),
                  ),
                  child: Text(
                    application.statusDisplay,
                    style: TextStyle(
                      color: application.statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                _buildApplicationDetail('Amount', application.formattedAmount),
                const SizedBox(width: 20),
                _buildApplicationDetail('Term', application.formattedTerm),
                const SizedBox(width: 20),
                _buildApplicationDetail('Purpose', application.purpose.length > 20 
                    ? '${application.purpose.substring(0, 20)}...' 
                    : application.purpose),
              ],
            ),

            const SizedBox(height: 12),

            if (application.status == 'PENDING') ...[
              Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      text: 'Review Application',
                      onPressed: () {
                        _reviewApplication(application);
                      },
                    ),
                  ),
                ],
              ),
            ] else if (application.status == 'AMENDED') ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Proposed Amount: KSh ${application.proposedAmount?.toStringAsFixed(0) ?? 'N/A'}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            TextButton(
              onPressed: () {
                context.push('/application-details', extra: application);
              },
              child: const Text('View Full Details'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApplicationDetail(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _approveLoanApplication(LoanApplication application) async {
  try {
    // Check wallet balance first
    final amount = application.proposedAmount ?? application.amount;
    final ability = await ref.read(adminWalletProvider.notifier)
        .checkDisbursementAbility(application.id, amount.toDouble());

    // ADD NULL CHECK HERE
    if (ability == null || !ability.canDisburse) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Insufficient Funds'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ability == null 
                  ? 'Unable to check wallet balance. Please try again.'
                  : 'You cannot approve this loan due to insufficient wallet balance.',
                style: TextStyle(
                  color: Colors.grey.shade700,
                ),
              ),
              if (ability != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBalanceRow(
                        'Required Amount',
                        'Ksh ${ability.requiredAmount.toStringAsFixed(0)}',
                        Colors.red,
                      ),
                      const SizedBox(height: 6),
                      _buildBalanceRow(
                        'Available Balance',
                        'Ksh ${ability.availableBalance.toStringAsFixed(0)}',
                        Colors.blue,
                      ),
                      const SizedBox(height: 6),
                      _buildBalanceRow(
                        'Shortfall',
                        'Ksh ${(ability.difference ?? 0).abs().toStringAsFixed(0)}',
                        Colors.orange,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Please deposit additional funds to your wallet before approving this loan.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            if (ability != null) ...[
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  context.push('/admin/wallet');
                },
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.primaryColor,
                ),
                child: const Text('Go to Wallet'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  // Still allow approval but show warning
                  _confirmLowBalanceApproval(application);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade600,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Approve Anyway'),
              ),
            ],
          ],
        ),
      );
      return;
    }

    // If wallet has sufficient balance, proceed with normal approval
    _confirmApplicationApproval(application);

  } catch (error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Error checking wallet balance: $error'),
        backgroundColor: Colors.red,
      ),
    );
  }
}

  Widget _buildBalanceRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  void _confirmLowBalanceApproval(LoanApplication application) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ Low Balance Warning'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your wallet balance is insufficient to disburse this loan.'),
            SizedBox(height: 8),
            Text('Approving this loan will:'),
            SizedBox(height: 4),
            Text('• Create a pending disbursement'),
            Text('• Require you to deposit funds before disbursement'),
            Text('• Prevent other disbursements until funded'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _proceedWithApproval(application);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Approve Anyway'),
          ),
        ],
      ),
    );
  }

  void _confirmApplicationApproval(LoanApplication application) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve Application'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to approve this loan application?',
              style: TextStyle(
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildApprovalDetail('Amount', application.formattedAmount),
                  _buildApprovalDetail('Term', application.formattedTerm),
                  _buildApprovalDetail('Applicant', application.applicantName ?? 'User'),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.green.shade300),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green.shade600, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          'Wallet balance sufficient',
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _proceedWithApproval(application);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Approve Loan'),
          ),
        ],
      ),
    );
  }

  Widget _buildApprovalDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  void _proceedWithApproval(LoanApplication application) {
    ref.read(adminLoanApplicationsProvider.notifier).updateApplicationStatus(
      application.id,
      'APPROVED',
    );
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Loan application approved successfully'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _reviewApplication(LoanApplication application) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Review Loan Application'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Applicant: ${application.applicantName ?? 'User ${application.userId.substring(0, 8)}...'}'),
            Text('Amount: ${application.formattedAmount}'),
            Text('Term: ${application.formattedTerm}'),
            Text('Purpose: ${application.purpose}'),
            const SizedBox(height: 16),
            const Text('Select action:'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _showRejectDialog(application);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
            ),
            child: const Text('Reject'),
          ),
          OutlinedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _showAmendDialog(application);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.orange,
              side: const BorderSide(color: Colors.orange),
            ),
            child: const Text('Amend'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _approveLoanApplication(application);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(LoanApplication application) {
    final TextEditingController reasonController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Application'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Application: ${application.formattedAmount}'),
            const SizedBox(height: 12),
            const Text('Reason for rejection:'),
            const SizedBox(height: 8),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                hintText: 'Enter rejection reason...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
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
              if (reasonController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please provide a rejection reason')),
                );
                return;
              }
              
              Navigator.of(context).pop();
              ref.read(adminLoanApplicationsProvider.notifier).updateApplicationStatus(
                application.id,
                'REJECTED',
                rejectionReason: reasonController.text,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reject Application'),
          ),
        ],
      ),
    );
  }

  void _showAmendDialog(LoanApplication application) {
    final TextEditingController amountController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Amend Application'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Original Amount: ${application.formattedAmount}'),
            const SizedBox(height: 12),
            const Text('Proposed Amount:'),
            const SizedBox(height: 8),
            TextField(
              controller: amountController,
              decoration: const InputDecoration(
                hintText: 'Enter proposed amount...',
                border: OutlineInputBorder(),
                prefixText: 'KSh ',
              ),
              keyboardType: TextInputType.number,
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
              final proposedAmount = double.tryParse(amountController.text);
              if (proposedAmount == null || proposedAmount <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a valid amount')),
                );
                return;
              }
              
              Navigator.of(context).pop();
              ref.read(adminLoanApplicationsProvider.notifier).updateApplicationStatus(
                application.id,
                'AMENDED',
                proposedAmount: proposedAmount,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Propose Amendment'),
          ),
        ],
      ),
    );
  }

  void _approveApplication(LoanApplication application) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve Application'),
        content: Text(
          'Are you sure you want to approve this loan application for ${application.formattedAmount}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              ref.read(adminLoanApplicationsProvider.notifier).updateApplicationStatus(
                application.id,
                'APPROVED',
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  String _getStatusDisplay(String status) {
    switch (status) {
      case 'PENDING':
        return 'Pending';
      case 'APPROVED':
        return 'Approved';
      case 'REJECTED':
        return 'Rejected';
      case 'AMENDED':
        return 'Amended';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'PENDING':
        return Colors.orange;
      case 'APPROVED':
        return Colors.green;
      case 'REJECTED':
        return Colors.red;
      case 'AMENDED':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }
}