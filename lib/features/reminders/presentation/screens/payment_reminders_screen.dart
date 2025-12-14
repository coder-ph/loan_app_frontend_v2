import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/reminders/presentation/providers/reminders_provider.dart';
import 'package:loan_app/features/reminders/data/models/reminder_models.dart';

class PaymentRemindersScreen extends ConsumerStatefulWidget {
  const PaymentRemindersScreen({super.key});

  @override
  ConsumerState<PaymentRemindersScreen> createState() => _PaymentRemindersScreenState();
}

class _PaymentRemindersScreenState extends ConsumerState<PaymentRemindersScreen> {
  @override
  void initState() {
    super.initState();
    // Load settings and upcoming payments when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(remindersProvider.notifier).loadSettings();
      ref.read(remindersProvider.notifier).loadUpcomingPayments();
    });
  }

  @override
  Widget build(BuildContext context) {
    final remindersState = ref.watch(remindersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Reminders'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            // Settings Saved Success Message
            if (remindersState.settingsSaved)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green.shade600),
                    const SizedBox(width: 8),
                    const Text(
                      'Settings saved successfully!',
                      style: TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

            // Reminder Settings Card
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Reminder Settings',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Notification Methods
                    const Text(
                      'Notification Methods',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    _buildMethodSwitch(
                      'Push Notifications',
                      'Receive reminders in the app',
                      remindersState.settings.pushEnabled,
                      (value) => _updateSettings(remindersState.settings.copyWith(pushEnabled: value)),
                    ),
                    
                    _buildMethodSwitch(
                      'SMS Messages',
                      'Receive reminders via text message',
                      remindersState.settings.smsEnabled,
                      (value) => _updateSettings(remindersState.settings.copyWith(smsEnabled: value)),
                    ),
                    
                    _buildMethodSwitch(
                      'Email Notifications',
                      'Receive reminders via email',
                      remindersState.settings.emailEnabled,
                      (value) => _updateSettings(remindersState.settings.copyWith(emailEnabled: value)),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Reminder Timing
                    const Text(
                      'Reminder Timing',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    _buildTimingSetting(
                      'Days Before Due Date',
                      remindersState.settings.daysBefore,
                      (value) => _updateSettings(remindersState.settings.copyWith(daysBefore: value)),
                    ),
                    
                    _buildMethodSwitch(
                      'Allow Weekend Reminders',
                      'Send reminders on Saturdays and Sundays',
                      remindersState.settings.allowWeekendReminders,
                      (value) => _updateSettings(remindersState.settings.copyWith(allowWeekendReminders: value)),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Save Settings Button
                    PrimaryButton(
                      text: 'Save Settings',
                      onPressed: remindersState.isLoading ? () {} : () {
                        ref.read(remindersProvider.notifier).saveSettings(remindersState.settings);
                      },
                      isLoading: remindersState.isLoading,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Upcoming Payments
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Upcoming Payments',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Manage reminders for your upcoming loan payments',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    if (remindersState.upcomingPayments.isEmpty) ...[
                      const Center(
                        child: Column(
                          children: [
                            Icon(Icons.event_available, size: 64, color: Colors.grey),
                            SizedBox(height: 16),
                            Text(
                              'No upcoming payments',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      ...remindersState.upcomingPayments.map((payment) => 
                        _buildPaymentReminderItem(payment)
                      ).toList(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodSwitch(String title, String subtitle, bool value, Function(bool) onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppTheme.primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _buildTimingSetting(String title, int value, Function(int) onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            value: value,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            items: const [
              DropdownMenuItem(value: 1, child: Text('1 day before')),
              DropdownMenuItem(value: 2, child: Text('2 days before')),
              DropdownMenuItem(value: 3, child: Text('3 days before')),
              DropdownMenuItem(value: 5, child: Text('5 days before')),
              DropdownMenuItem(value: 7, child: Text('1 week before')),
            ],
            onChanged: (newValue) {
              if (newValue != null) {
                onChanged(newValue);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentReminderItem(UpcomingPayment payment) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    payment.loanAmount,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(payment.formattedAmount),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        payment.formattedDueDate,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: payment.dueStatusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: payment.dueStatusColor),
                        ),
                        child: Text(
                          payment.dueStatus,
                          style: TextStyle(
                            color: payment.dueStatusColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Switch(
              value: payment.hasReminder,
              onChanged: (value) {
                ref.read(remindersProvider.notifier).toggleReminder(payment.loanId, value);
              },
              activeColor: AppTheme.primaryColor,
            ),
          ],
        ),
      ),
    );
  }

  void _updateSettings(ReminderSettings newSettings) {
    
    ref.read(remindersProvider.notifier).saveSettings(newSettings);
  }
}