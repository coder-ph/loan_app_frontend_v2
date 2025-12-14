import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/loans_advanced/data/models/reporting_models.dart';
import 'package:loan_app/features/loans_advanced/presentation/providers/reporting_provider.dart';

class CustomReportScreen extends ConsumerStatefulWidget {
  const CustomReportScreen({super.key});

  @override
  ConsumerState<CustomReportScreen> createState() => _CustomReportScreenState();
}

class _CustomReportScreenState extends ConsumerState<CustomReportScreen> {
  final _formKey = GlobalKey<FormState>();
  DateTime? _startDate;
  DateTime? _endDate;
  String _selectedReportType = 'FINANCIAL_SUMMARY';
  String _selectedFormat = 'PDF';
  final List<String> _selectedColumns = [];
  bool _includeCharts = true;

  final List<String> _reportTypes = [
    'FINANCIAL_SUMMARY',
    'TRANSACTION_REPORT',
    'LOAN_PORTFOLIO',
    'CUSTOMER_ANALYTICS',
    'DISBURSEMENT_REPORT'
  ];

  final List<String> _formats = ['PDF', 'CSV', 'EXCEL'];
  
  final List<String> _availableColumns = [
    'Date',
    'Amount',
    'Type',
    'Status',
    'Customer',
    'Loan ID',
    'Reference',
    'Description'
  ];

  void _generateReport() {
    if (!_formKey.currentState!.validate()) return;

    // Create filter
    final filter = ReportFilter(
      startDate: _startDate,
      endDate: _endDate,
    );

    // Create export request
    final request = ExportRequest(
      format: _selectedFormat,
      filter: filter,
      columns: _selectedColumns,
      includeCharts: _includeCharts,
    );

    // Export report
    ref.read(reportingProvider.notifier).exportReport(request).then((success) {
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report generated successfully')),
        );
      }
    });
  }

  void _toggleColumn(String column) {
    setState(() {
      if (_selectedColumns.contains(column)) {
        _selectedColumns.remove(column);
      } else {
        _selectedColumns.add(column);
      }
    });
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final reportingState = ref.watch(reportingProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Custom Report Generator'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: reportingState.isExporting
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Report Type
                    const Text(
                      'Report Type',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedReportType,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'Select report type',
                      ),
                      onChanged: (String? newValue) {
                        setState(() {
                          _selectedReportType = newValue!;
                        });
                      },
                      items: _reportTypes.map((String type) {
                        return DropdownMenuItem<String>(
                          value: type,
                          child: Text(_getReportTypeDisplay(type)),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 16),

                    // Date Range
                    const Text(
                      'Date Range',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectDate(context, true),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                labelText: 'Start Date',
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _startDate != null
                                        ? '${_startDate!.day}/${_startDate!.month}/${_startDate!.year}'
                                        : 'Select start date',
                                  ),
                                  const Icon(Icons.calendar_today),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectDate(context, false),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                labelText: 'End Date',
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _endDate != null
                                        ? '${_endDate!.day}/${_endDate!.month}/${_endDate!.year}'
                                        : 'Select end date',
                                  ),
                                  const Icon(Icons.calendar_today),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Export Format
                    const Text(
                      'Export Format',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedFormat,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'Select format',
                      ),
                      onChanged: (String? newValue) {
                        setState(() {
                          _selectedFormat = newValue!;
                        });
                      },
                      items: _formats.map((String format) {
                        return DropdownMenuItem<String>(
                          value: format,
                          child: Text(format),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 16),

                    // Include Charts
                    SwitchListTile(
                      title: const Text('Include Charts and Graphs'),
                      value: _includeCharts,
                      onChanged: (value) {
                        setState(() {
                          _includeCharts = value;
                        });
                      },
                    ),

                    const SizedBox(height: 16),

                    // Columns Selection
                    const Text(
                      'Select Columns to Include',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _availableColumns.map((column) {
                        final isSelected = _selectedColumns.contains(column);
                        return FilterChip(
                          label: Text(column),
                          selected: isSelected,
                          onSelected: (selected) => _toggleColumn(column),
                          checkmarkColor: Colors.white,
                          selectedColor: AppTheme.primaryColor,
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 32),

                    // Generate Button
                    PrimaryButton(
                      onPressed: _generateReport,
                      text: 'Generate Report',
                      isFullWidth: true,
                    ),

                    const SizedBox(height: 16),

                    // Preview Section
                    if (_selectedColumns.isNotEmpty) ...[
                      const Divider(),
                      const SizedBox(height: 16),
                      const Text(
                        'Report Preview',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Report Type: ${_getReportTypeDisplay(_selectedReportType)}',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              if (_startDate != null && _endDate != null)
                                Text('Date Range: ${_startDate!.day}/${_startDate!.month}/${_startDate!.year} - ${_endDate!.day}/${_endDate!.month}/${_endDate!.year}'),
                              Text('Format: $_selectedFormat'),
                              Text('Columns: ${_selectedColumns.join(', ')}'),
                              Text('Include Charts: $_includeCharts'),
                            ],
                          ),
                        ),
                      ),
                    ],

                    // Error Display
                    if (reportingState.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          reportingState.error!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  String _getReportTypeDisplay(String type) {
    switch (type) {
      case 'FINANCIAL_SUMMARY':
        return 'Financial Summary';
      case 'TRANSACTION_REPORT':
        return 'Transaction Report';
      case 'LOAN_PORTFOLIO':
        return 'Loan Portfolio';
      case 'CUSTOMER_ANALYTICS':
        return 'Customer Analytics';
      case 'DISBURSEMENT_REPORT':
        return 'Disbursement Report';
      default:
        return type;
    }
  }
}