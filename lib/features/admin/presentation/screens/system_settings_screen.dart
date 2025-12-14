import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';

class SystemSettingsScreen extends ConsumerStatefulWidget {
  const SystemSettingsScreen({super.key});

  @override
  ConsumerState<SystemSettingsScreen> createState() => _SystemSettingsScreenState();
}

class _SystemSettingsScreenState extends ConsumerState<SystemSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  
  bool _maintenanceMode = false;
  bool _newRegistrations = true;
  bool _autoApproveLoans = false;
  double _maxLoanAmount = 100000.0;
  double _interestRate = 12.5;
  int _maxLoanTerm = 36;
  String _systemCurrency = 'Ksh';
  String _smtpServer = '';
  String _smtpPort = '587';
  bool _emailNotifications = true;
  bool _smsNotifications = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('System Settings'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveSettings,
            tooltip: 'Save Settings',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader('System Status'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildSwitchSetting(
                        'Maintenance Mode',
                        'Put the system in maintenance mode',
                        _maintenanceMode,
                        (value) => setState(() => _maintenanceMode = value),
                      ),
                      _buildDivider(),
                      _buildSwitchSetting(
                        'Allow New Registrations',
                        'Allow new users to register',
                        _newRegistrations,
                        (value) => setState(() => _newRegistrations = value),
                      ),
                      _buildDivider(),
                      _buildSwitchSetting(
                        'Auto-approve Loans',
                        'Automatically approve loans meeting criteria',
                        _autoApproveLoans,
                        (value) => setState(() => _autoApproveLoans = value),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              _buildSectionHeader('Loan Configuration'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildNumberInput(
                        'Maximum Loan Amount ($_systemCurrency)',
                        'Maximum amount a user can borrow',
                        _maxLoanAmount.toString(),
                        (value) {
                          final amount = double.tryParse(value);
                          if (amount != null) {
                            setState(() => _maxLoanAmount = amount);
                          }
                        },
                      ),
                      _buildDivider(),
                      _buildNumberInput(
                        'Default Interest Rate (%)',
                        'Annual interest rate for loans',
                        _interestRate.toString(),
                        (value) {
                          final rate = double.tryParse(value);
                          if (rate != null) {
                            setState(() => _interestRate = rate);
                          }
                        },
                      ),
                      _buildDivider(),
                      _buildNumberInput(
                        'Maximum Loan Term (months)',
                        'Maximum repayment period in months',
                        _maxLoanTerm.toString(),
                        (value) {
                          final term = int.tryParse(value);
                          if (term != null) {
                            setState(() => _maxLoanTerm = term);
                          }
                        },
                      ),
                      _buildDivider(),
                      _buildDropdownSetting(
                        'System Currency',
                        'Default currency for the system',
                        _systemCurrency,
                        ['Ksh', 'USD', 'EUR', 'GBP'],
                        (value) => setState(() => _systemCurrency = value!),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              _buildSectionHeader('Notification Settings'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildSwitchSetting(
                        'Email Notifications',
                        'Send notifications via email',
                        _emailNotifications,
                        (value) => setState(() => _emailNotifications = value),
                      ),
                      _buildDivider(),
                      _buildSwitchSetting(
                        'SMS Notifications',
                        'Send notifications via SMS',
                        _smsNotifications,
                        (value) => setState(() => _smsNotifications = value),
                      ),
                      _buildDivider(),
                      _buildTextInput(
                        'SMTP Server',
                        'Email server for notifications',
                        _smtpServer,
                        (value) => setState(() => _smtpServer = value),
                      ),
                      _buildDivider(),
                      _buildTextInput(
                        'SMTP Port',
                        'Port for email server',
                        _smtpPort,
                        (value) => setState(() => _smtpPort = value),
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              _buildSectionHeader('System Actions'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildActionButton(
                        'Clear Cache',
                        Icons.cached,
                        Colors.orange,
                        _clearCache,
                      ),
                      _buildDivider(),
                      _buildActionButton(
                        'Backup Database',
                        Icons.backup,
                        Colors.blue,
                        _backupDatabase,
                      ),
                      _buildDivider(),
                      _buildActionButton(
                        'System Diagnostics',
                        Icons.medical_services,
                        Colors.green,
                        _runDiagnostics,
                      ),
                      _buildDivider(),
                      _buildActionButton(
                        'View Logs',
                        Icons.list_alt,
                        Colors.purple,
                        _viewLogs,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),

              Center(
                child: PrimaryButton(
                  onPressed: _saveSettings,
                  text: 'Save System Settings',
                  width: 250,
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),
      ),
    );
  }

  Widget _buildSwitchSetting(String title, String subtitle, bool value, Function(bool) onChanged) {
    return ListTile(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: TextStyle(color: Colors.grey.shade600)),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.primaryColor,
      ),
    );
  }

  Widget _buildTextInput(String label, String hint, String value, Function(String) onChanged, {TextInputType keyboardType = TextInputType.text}) {
    return TextFormField(
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
      keyboardType: keyboardType,
      initialValue: value,
      onChanged: onChanged,
    );
  }

  Widget _buildNumberInput(String label, String hint, String value, Function(String) onChanged) {
    return TextFormField(
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
      keyboardType: TextInputType.number,
      initialValue: value,
      onChanged: onChanged,
    );
  }

  Widget _buildDropdownSetting(String label, String hint, String value, List<String> options, Function(String?) onChanged) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
      value: value,
      items: options.map((String option) {
        return DropdownMenuItem<String>(
          value: option,
          child: Text(option),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildActionButton(String title, IconData icon, Color color, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, thickness: 1);
  }

  void _saveSettings() {
    if (_formKey.currentState?.validate() ?? false) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('System settings saved successfully'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _clearCache() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Cache'),
        content: const Text('Are you sure you want to clear all cached data? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Cache cleared successfully'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _backupDatabase() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Database backup initiated'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  void _runDiagnostics() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('System diagnostics completed'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _viewLogs() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Log viewer coming soon')),
    );
  }
}