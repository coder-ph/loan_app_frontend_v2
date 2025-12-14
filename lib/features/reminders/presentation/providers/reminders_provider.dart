import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:loan_app/features/reminders/data/models/reminder_models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:loan_app/shared/services/api_service.dart';

class RemindersState {
  final ReminderSettings settings;
  final List<UpcomingPayment> upcomingPayments;
  final bool isLoading;
  final String? error;
  final bool settingsSaved;

  RemindersState({
    required this.settings,
    this.upcomingPayments = const [],
    this.isLoading = false,
    this.error,
    this.settingsSaved = false,
  });

  RemindersState copyWith({
    ReminderSettings? settings,
    List<UpcomingPayment>? upcomingPayments,
    bool? isLoading,
    String? error,
    bool? settingsSaved,
  }) {
    return RemindersState(
      settings: settings ?? this.settings,
      upcomingPayments: upcomingPayments ?? this.upcomingPayments,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      settingsSaved: settingsSaved ?? this.settingsSaved,
    );
  }
}

class RemindersNotifier extends Notifier<RemindersState> {
  static const String _settingsKey = 'reminder_settings';

  @override
  RemindersState build() {
    return RemindersState(
      settings: ReminderSettings.defaultSettings(),
      upcomingPayments: [],
    );
  }

  Future<void> loadSettings() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      // Try to load from backend first
      final response = await ApiService.get('/reminders/settings');
      
      if (response.data['success'] == true) {
        final settings = ReminderSettings.fromJson(response.data['data']);
        state = state.copyWith(settings: settings, isLoading: false);
        
        // Also save to local storage for offline access
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_settingsKey, json.encode(settings.toJson()));
      } else {
        // If backend fails, try local storage
        await _loadSettingsFromLocal();
      }
    } catch (error) {
      // If backend fails, try local storage
      await _loadSettingsFromLocal();
    }
  }

  Future<void> _loadSettingsFromLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settingsJson = prefs.getString(_settingsKey);
      
      if (settingsJson != null) {
        final settingsMap = json.decode(settingsJson);
        final settings = ReminderSettings.fromJson(settingsMap);
        state = state.copyWith(settings: settings, isLoading: false);
      } else {
        // Use default settings if none saved
        state = state.copyWith(isLoading: false);
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error loading reminder settings: $error',
        isLoading: false,
      );
    }
  }

  Future<void> saveSettings(ReminderSettings newSettings) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      // Save to backend
      final response = await ApiService.post('/reminders/settings', data: newSettings.toJson());
      
      if (response.data['success'] == true) {
        // Also save to local storage for offline access
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_settingsKey, json.encode(newSettings.toJson()));
        
        state = state.copyWith(
          settings: newSettings,
          isLoading: false,
          settingsSaved: true,
        );
        
        // Reset saved flag after a delay
        Future.delayed(const Duration(seconds: 2), () {
          state = state.copyWith(settingsSaved: false);
        });
      } else {
        throw Exception(response.data['message'] ?? 'Failed to save settings');
      }
    } catch (error) {
      // If backend fails, save locally only
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_settingsKey, json.encode(newSettings.toJson()));
      
      state = state.copyWith(
        settings: newSettings,
        isLoading: false,
        settingsSaved: true,
        error: 'Settings saved locally (offline mode)',
      );
      
      // Reset saved flag and error after a delay
      Future.delayed(const Duration(seconds: 2), () {
        state = state.copyWith(settingsSaved: false, error: null);
      });
    }
  }

  Future<void> loadUpcomingPayments() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await ApiService.get('/reminders/upcoming-payments', queryParameters: {
        'limit': 50, // Get all upcoming payments
        'status': 'active', // Only active loans
      });
      
      if (response.data['success'] == true) {
        final data = response.data['data'] as List;
        final payments = data.map((item) => UpcomingPayment.fromJson(item)).toList();
        
        state = state.copyWith(
          upcomingPayments: payments,
          isLoading: false,
        );
      } else {
        throw Exception(response.data['message'] ?? 'Failed to load upcoming payments');
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error loading upcoming payments: $error',
        isLoading: false,
      );
    }
  }

  Future<void> toggleReminder(String loanId, bool enabled) async {
    try {
      final response = await ApiService.patch('/reminders/toggle/$loanId', data: {
        'enabled': enabled,
      });
      
      if (response.data['success'] == true) {
        // Update the local state to reflect the change
        final updatedPayments = state.upcomingPayments.map((payment) {
          if (payment.loanId == loanId) {
            return UpcomingPayment(
              loanId: payment.loanId,
              loanAmount: payment.loanAmount,
              dueDate: payment.dueDate,
              amountDue: payment.amountDue,
              hasReminder: enabled,
            );
          }
          return payment;
        }).toList();
        
        state = state.copyWith(upcomingPayments: updatedPayments);
      } else {
        throw Exception(response.data['message'] ?? 'Failed to toggle reminder');
      }
    } catch (error) {
      // If API fails, still update UI optimistically
      final updatedPayments = state.upcomingPayments.map((payment) {
        if (payment.loanId == loanId) {
          return UpcomingPayment(
            loanId: payment.loanId,
            loanAmount: payment.loanAmount,
            dueDate: payment.dueDate,
            amountDue: payment.amountDue,
            hasReminder: enabled,
          );
        }
        return payment;
      }).toList();
      
      state = state.copyWith(upcomingPayments: updatedPayments);
      
      // Show error message
      state = state.copyWith(
        error: 'Reminder updated locally. Please check your connection.',
      );
      
      // Clear error after delay
      Future.delayed(const Duration(seconds: 3), () {
        state = state.copyWith(error: null);
      });
    }
  }

  Future<void> bulkUpdateReminders(List<String> loanIds, bool enabled) async {
    try {
      final response = await ApiService.post('/reminders/bulk-update', data: {
        'loanIds': loanIds,
        'enabled': enabled,
      });
      
      if (response.data['success'] == true) {
        // Update all specified payments in local state
        final updatedPayments = state.upcomingPayments.map((payment) {
          if (loanIds.contains(payment.loanId)) {
            return UpcomingPayment(
              loanId: payment.loanId,
              loanAmount: payment.loanAmount,
              dueDate: payment.dueDate,
              amountDue: payment.amountDue,
              hasReminder: enabled,
            );
          }
          return payment;
        }).toList();
        
        state = state.copyWith(upcomingPayments: updatedPayments);
      } else {
        throw Exception(response.data['message'] ?? 'Failed to update reminders');
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error updating reminders: $error',
      );
      
      // Clear error after delay
      Future.delayed(const Duration(seconds: 3), () {
        state = state.copyWith(error: null);
      });
    }
  }

  Future<void> testReminder() async {
    try {
      final response = await ApiService.post('/reminders/test');
      
      if (response.data['success'] == true) {
        state = state.copyWith(
          error: 'Test reminder sent successfully!',
        );
      } else {
        throw Exception(response.data['message'] ?? 'Failed to send test reminder');
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error sending test reminder: $error',
      );
    }
    
    
    Future.delayed(const Duration(seconds: 3), () {
      state = state.copyWith(error: null);
    });
  }

  void resetSaveStatus() {
    state = state.copyWith(settingsSaved: false);
  }

 
  Future<void> refreshAll() async {
    await Future.wait([
      loadSettings(),
      loadUpcomingPayments(),
    ]);
  }
}

final remindersProvider = NotifierProvider<RemindersNotifier, RemindersState>(() {
  return RemindersNotifier();
});