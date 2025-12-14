import 'package:flutter/material.dart';

class ReminderSettings {
  final bool pushEnabled;
  final bool smsEnabled;
  final bool emailEnabled;
  final int daysBefore;
  final bool allowWeekendReminders;
  final String reminderTime;

  ReminderSettings({
    required this.pushEnabled,
    required this.smsEnabled,
    required this.emailEnabled,
    required this.daysBefore,
    required this.allowWeekendReminders,
    required this.reminderTime,
  });

  
  ReminderSettings copyWith({
    bool? pushEnabled,
    bool? smsEnabled,
    bool? emailEnabled,
    int? daysBefore,
    bool? allowWeekendReminders,
    String? reminderTime,
  }) {
    return ReminderSettings(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      smsEnabled: smsEnabled ?? this.smsEnabled,
      emailEnabled: emailEnabled ?? this.emailEnabled,
      daysBefore: daysBefore ?? this.daysBefore,
      allowWeekendReminders: allowWeekendReminders ?? this.allowWeekendReminders,
      reminderTime: reminderTime ?? this.reminderTime,
    );
  }

  factory ReminderSettings.defaultSettings() {
    return ReminderSettings(
      pushEnabled: true,
      smsEnabled: false,
      emailEnabled: false,
      daysBefore: 3,
      allowWeekendReminders: false,
      reminderTime: "09:00",
    );
  }

  factory ReminderSettings.fromJson(Map<String, dynamic> json) {
    return ReminderSettings(
      pushEnabled: json['pushEnabled'] ?? true,
      smsEnabled: json['smsEnabled'] ?? false,
      emailEnabled: json['emailEnabled'] ?? false,
      daysBefore: json['daysBefore'] ?? 3,
      allowWeekendReminders: json['allowWeekendReminders'] ?? false,
      reminderTime: json['reminderTime'] ?? "09:00",
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pushEnabled': pushEnabled,
      'smsEnabled': smsEnabled,
      'emailEnabled': emailEnabled,
      'daysBefore': daysBefore,
      'allowWeekendReminders': allowWeekendReminders,
      'reminderTime': reminderTime,
    };
  }

  List<String> get enabledMethods {
    final methods = <String>[];
    if (pushEnabled) methods.add('push');
    if (smsEnabled) methods.add('sms');
    if (emailEnabled) methods.add('email');
    return methods;
  }

  String get methodsDisplay {
    final methods = [];
    if (pushEnabled) methods.add('Push');
    if (smsEnabled) methods.add('SMS');
    if (emailEnabled) methods.add('Email');
    return methods.join(', ');
  }
}

class UpcomingPayment {
  final String loanId;
  final String loanAmount;
  final DateTime dueDate;
  final double amountDue;
  final bool hasReminder;

  UpcomingPayment({
    required this.loanId,
    required this.loanAmount,
    required this.dueDate,
    required this.amountDue,
    required this.hasReminder,
  });

  factory UpcomingPayment.fromJson(Map<String, dynamic> json) {
    return UpcomingPayment(
      loanId: json['loanId'],
      loanAmount: json['loanAmount'] ?? '',
      dueDate: DateTime.parse(json['dueDate']),
      amountDue: (json['amountDue'] ?? 0).toDouble(),
      hasReminder: json['hasReminder'] ?? false,
    );
  }

  String get formattedDueDate => '${dueDate.day}/${dueDate.month}/${dueDate.year}';
  String get formattedAmount => 'KSh ${amountDue.toStringAsFixed(0)}';
  int get daysUntilDue => dueDate.difference(DateTime.now()).inDays;

  String get dueStatus {
    if (daysUntilDue < 0) return 'Overdue';
    if (daysUntilDue == 0) return 'Due today';
    if (daysUntilDue == 1) return 'Due tomorrow';
    return 'Due in $daysUntilDue days';
  }

  Color get dueStatusColor {
    if (daysUntilDue < 0) return Colors.red;
    if (daysUntilDue <= 3) return Colors.orange;
    return Colors.green;
  }
}