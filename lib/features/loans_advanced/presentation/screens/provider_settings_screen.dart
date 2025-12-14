import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/loans_advanced/presentation/providers/provider_provider.dart';
import 'package:loan_app/features/loans_advanced/data/models/provider_models.dart';

class ProviderSettingsScreen extends ConsumerStatefulWidget {
  const ProviderSettingsScreen({super.key});

  @override
  ConsumerState<ProviderSettingsScreen> createState() => _ProviderSettingsScreenState();
}

class _ProviderSettingsScreenState extends ConsumerState<ProviderSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late ProviderSettings _currentSettings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(providerProvider.notifier).loadProviderSettings();
    });
  }

  @override
  Widget build(BuildContext context) {
    final providerState = ref.watch(providerProvider);
    _currentSettings = providerState.settings ?? ProviderSettings.fromJson({});

    return Scaffold(
      appBar: AppBar(
        title: const Text('Provider Settings'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: providerState.isLoading && providerState.settings == null
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    // Loan Settings Section
                    _buildSectionHeader('Loan Settings'),
                    _buildNumberField(
                      label: 'Minimum Loan Amount (KSh)',
                      initialValue: _currentSettings.minLoanAmount.toString(),
                      onSaved: (value) => _currentSettings = _currentSettings.copyWith(
                        minLoanAmount: int.tryParse(value ?? '1000') ?? 1000,
                      ),
                    ),
                    _buildNumberField(
                      label: 'Maximum Loan Amount (KSh)',
                      initialValue: _currentSettings.maxLoanAmount.toString(),
                      onSaved: (value) => _currentSettings = _currentSettings.copyWith(
                        maxLoanAmount: int.tryParse(value ?? '500000') ?? 500000,
                      ),
                    ),
                    _buildNumberField(
                      label: 'Commission Rate (%)',
                      initialValue: (_currentSettings.commissionRate * 100).toString(),
                      onSaved: (value) => _currentSettings = _currentSettings.copyWith(
                        commissionRate: (double.tryParse(value ?? '5') ?? 5) / 100,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Auto-approval Settings
                    _buildSectionHeader('Auto-approval Settings'),
                    SwitchListTile(
                      title: const Text('Enable Auto-approval for Small Loans'),
                      value: _currentSettings.autoApproveSmallLoans,
                      onChanged: (value) => setState(() {
                        _currentSettings = _currentSettings.copyWith(
                          autoApproveSmallLoans: value,
                        );
                      }),
                    ),
                    if (_currentSettings.autoApproveSmallLoans)
                      _buildNumberField(
                        label: 'Auto-approval Threshold (KSh)',
                        initialValue: _currentSettings.autoApproveThreshold.toString(),
                        onSaved: (value) => _currentSettings = _currentSettings.copyWith(
                          autoApproveThreshold: double.tryParse(value ?? '50000') ?? 50000,
                        ),
                      ),

                    const SizedBox(height: 20),

                    // Notification Settings
                    _buildSectionHeader('Notification Settings'),
                    SwitchListTile(
                      title: const Text('Email Notifications'),
                      value: _currentSettings.emailNotifications,
                      onChanged: (value) => setState(() {
                        _currentSettings = _currentSettings.copyWith(
                          emailNotifications: value,
                        );
                      }),
                    ),
                    SwitchListTile(
                      title: const Text('SMS Notifications'),
                      value: _currentSettings.smsNotifications,
                      onChanged: (value) => setState(() {
                        _currentSettings = _currentSettings.copyWith(
                          smsNotifications: value,
                        );
                      }),
                    ),

                    const SizedBox(height: 20),

                    // Working Hours
                    _buildSectionHeader('Working Hours'),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTimeField(
                            label: 'Start Time',
                            initialValue: _currentSettings.workingHoursStart,
                            onSaved: (value) => _currentSettings = _currentSettings.copyWith(
                              workingHoursStart: value ?? '09:00',
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTimeField(
                            label: 'End Time',
                            initialValue: _currentSettings.workingHoursEnd,
                            onSaved: (value) => _currentSettings = _currentSettings.copyWith(
                              workingHoursEnd: value ?? '17:00',
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 32),

                    // Save Button
                    PrimaryButton(
                      onPressed: _saveSettings,
                      text: 'Save Settings',
                    ),

                    if (providerState.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          providerState.error!,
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

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppTheme.primaryColor,
        ),
      ),
    );
  }

  Widget _buildNumberField({
    required String label,
    required String initialValue,
    required Function(String?) onSaved,
  }) {
    return TextFormField(
      initialValue: initialValue,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      keyboardType: TextInputType.number,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'This field is required';
        }
        final numValue = num.tryParse(value);
        if (numValue == null) {
          return 'Please enter a valid number';
        }
        return null;
      },
      onSaved: onSaved,
    );
  }

  Widget _buildTimeField({
    required String label,
    required String initialValue,
    required Function(String?) onSaved,
  }) {
    return TextFormField(
      initialValue: initialValue,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        hintText: 'HH:MM',
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'This field is required';
        }
        if (!RegExp(r'^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$').hasMatch(value)) {
          return 'Please enter time in HH:MM format';
        }
        return null;
      },
      onSaved: onSaved,
    );
  }

  void _saveSettings() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      
      final success = await ref.read(providerProvider.notifier).updateProviderSettings(_currentSettings);
      
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings updated successfully')),
        );
      }
    }
  }
}

// Add this extension to ProviderSettings for the copyWith method
extension ProviderSettingsCopyWith on ProviderSettings {
  ProviderSettings copyWith({
    double? commissionRate,
    int? maxLoanAmount,
    int? minLoanAmount,
    List<int>? allowedTerms,
    bool? autoApproveSmallLoans,
    double? autoApproveThreshold,
    bool? emailNotifications,
    bool? smsNotifications,
    String? workingHoursStart,
    String? workingHoursEnd,
    String? paymentMethod,
  }) {
    return ProviderSettings(
      commissionRate: commissionRate ?? this.commissionRate,
      paymentMethod: paymentMethod ?? this.paymentMethod, 
      maxLoanAmount: maxLoanAmount ?? this.maxLoanAmount,
      minLoanAmount: minLoanAmount ?? this.minLoanAmount,
      allowedTerms: allowedTerms ?? this.allowedTerms,
      autoApproveSmallLoans: autoApproveSmallLoans ?? this.autoApproveSmallLoans,
      autoApproveThreshold: autoApproveThreshold ?? this.autoApproveThreshold,
      emailNotifications: emailNotifications ?? this.emailNotifications,
      smsNotifications: smsNotifications ?? this.smsNotifications,
      workingHoursStart: workingHoursStart ?? this.workingHoursStart,
      workingHoursEnd: workingHoursEnd ?? this.workingHoursEnd,
    );
  }
}