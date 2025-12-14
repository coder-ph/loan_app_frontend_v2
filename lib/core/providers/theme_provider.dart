import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';

class ThemeState {
  final AppThemeMode themeMode;
  final ThemeData themeData;

  ThemeState({
    required this.themeMode,
    required this.themeData,
  });

  ThemeState copyWith({
    AppThemeMode? themeMode,
    ThemeData? themeData,
  }) {
    return ThemeState(
      themeMode: themeMode ?? this.themeMode,
      themeData: themeData ?? this.themeData,
    );
  }
}

class ThemeNotifier extends Notifier<ThemeState> {
  @override
  ThemeState build() {
    // Initial state will be set in initializeTheme
    return ThemeState(
      themeMode: AppThemeMode.system,
      themeData: AppTheme.lightTheme,
    );
  }

  Future<void> initializeTheme() async {
    final savedTheme = await AppTheme.getSavedTheme();
    final platformBrightness = WidgetsBinding.instance.window.platformBrightness;
    
    state = ThemeState(
      themeMode: savedTheme,
      themeData: AppTheme.getThemeByMode(savedTheme, platformBrightness),
    );
  }

  Future<void> setTheme(AppThemeMode themeMode) async {
    final platformBrightness = WidgetsBinding.instance.window.platformBrightness;
    final newThemeData = AppTheme.getThemeByMode(themeMode, platformBrightness);
    
    await AppTheme.saveTheme(themeMode);
    
    state = state.copyWith(
      themeMode: themeMode,
      themeData: newThemeData,
    );
  }

  void updateForPlatformBrightness(Brightness brightness) {
    if (state.themeMode == AppThemeMode.system) {
      final newThemeData = AppTheme.getThemeByMode(AppThemeMode.system, brightness);
      state = state.copyWith(themeData: newThemeData);
    }
  }
}

final themeProvider = NotifierProvider<ThemeNotifier, ThemeState>(() {
  return ThemeNotifier();
});