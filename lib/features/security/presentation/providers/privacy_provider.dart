import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:loan_app/core/utils/security_utils.dart';

class PrivacyState {
  final bool autoLogoutEnabled;
  final int autoLogoutMinutes;
  final bool dataMaskingEnabled;
  final bool analyticsEnabled;
  final bool crashReportingEnabled;

  PrivacyState({
    this.autoLogoutEnabled = true,
    this.autoLogoutMinutes = 30,
    this.dataMaskingEnabled = true,
    this.analyticsEnabled = true,
    this.crashReportingEnabled = true,
  });

  PrivacyState copyWith({
    bool? autoLogoutEnabled,
    int? autoLogoutMinutes,
    bool? dataMaskingEnabled,
    bool? analyticsEnabled,
    bool? crashReportingEnabled,
  }) {
    return PrivacyState(
      autoLogoutEnabled: autoLogoutEnabled ?? this.autoLogoutEnabled,
      autoLogoutMinutes: autoLogoutMinutes ?? this.autoLogoutMinutes,
      dataMaskingEnabled: dataMaskingEnabled ?? this.dataMaskingEnabled,
      analyticsEnabled: analyticsEnabled ?? this.analyticsEnabled,
      crashReportingEnabled: crashReportingEnabled ?? this.crashReportingEnabled,
    );
  }
}

class PrivacyNotifier extends Notifier<PrivacyState> {
  @override
  PrivacyState build() {
    return PrivacyState();
  }

  Future<void> loadPrivacySettings() async {
    final prefs = await SharedPreferences.getInstance();
    
    state = state.copyWith(
      autoLogoutEnabled: prefs.getBool('auto_logout_enabled') ?? true,
      autoLogoutMinutes: prefs.getInt('auto_logout_minutes') ?? 30,
      dataMaskingEnabled: prefs.getBool('data_masking_enabled') ?? true,
      analyticsEnabled: prefs.getBool('analytics_enabled') ?? true,
      crashReportingEnabled: prefs.getBool('crash_reporting_enabled') ?? true,
    );
  }

  Future<void> updateAutoLogout(bool enabled, int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_logout_enabled', enabled);
    await prefs.setInt('auto_logout_minutes', minutes);
    
    state = state.copyWith(
      autoLogoutEnabled: enabled,
      autoLogoutMinutes: minutes,
    );
  }

  Future<void> updateDataMasking(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('data_masking_enabled', enabled);
    
    state = state.copyWith(dataMaskingEnabled: enabled);
  }

  Future<void> updateAnalytics(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('analytics_enabled', enabled);
    
    state = state.copyWith(analyticsEnabled: enabled);
  }

  Future<void> updateCrashReporting(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('crash_reporting_enabled', enabled);
    
    state = state.copyWith(crashReportingEnabled: enabled);
  }

  String maskSensitiveData(String data, {String type = 'phone'}) {
    if (!state.dataMaskingEnabled) return data;
    
    switch (type) {
      case 'phone':
        return SecurityUtils.maskPhoneNumber(data);
      case 'email':
        return SecurityUtils.maskEmail(data);
      case 'general':
        return SecurityUtils.maskString(data);
      default:
        return data;
    }
  }
}

final privacyProvider = NotifierProvider<PrivacyNotifier, PrivacyState>(() {
  return PrivacyNotifier();
});