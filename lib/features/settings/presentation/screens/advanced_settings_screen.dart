import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/providers/theme_provider.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/security/presentation/providers/privacy_provider.dart';

class AdvancedSettingsScreen extends ConsumerStatefulWidget {
  const AdvancedSettingsScreen({super.key});

  @override
  ConsumerState<AdvancedSettingsScreen> createState() => _AdvancedSettingsScreenState();
}

class _AdvancedSettingsScreenState extends ConsumerState<AdvancedSettingsScreen> {
  final Map<String, bool> _gestureSettings = {
    'swipe_navigation': true,
    'double_tap_actions': false,
    'long_press_preview': true,
  };

  final Map<String, bool> _animationSettings = {
    'page_transitions': true,
    'micro_animations': true,
    'reduce_motion': false,
  };

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final privacyState = ref.watch(privacyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Advanced Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Theme Settings
          _buildSectionHeader('Appearance'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Theme',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildThemeSelector(themeState.themeMode),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Gesture Settings
          _buildSectionHeader('Gestures & Interactions'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Gesture Controls',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._gestureSettings.entries.map((entry) => 
                    _buildSettingSwitch(
                      title: _getGestureSettingTitle(entry.key),
                      subtitle: _getGestureSettingDescription(entry.key),
                      value: entry.value,
                      onChanged: (value) {
                        setState(() {
                          _gestureSettings[entry.key] = value;
                        });
                      },
                    )
                  ).toList(),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Animation Settings
          _buildSectionHeader('Animations'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Animation Preferences',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._animationSettings.entries.map((entry) => 
                    _buildSettingSwitch(
                      title: _getAnimationSettingTitle(entry.key),
                      subtitle: _getAnimationSettingDescription(entry.key),
                      value: entry.value,
                      onChanged: (value) {
                        setState(() {
                          _animationSettings[entry.key] = value;
                        });
                      },
                    )
                  ).toList(),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Privacy Settings
          _buildSectionHeader('Privacy & Security'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSettingSwitch(
                    title: 'Auto Logout',
                    subtitle: 'Automatically log out after period of inactivity',
                    value: privacyState.autoLogoutEnabled,
                    onChanged: (value) {
                      ref.read(privacyProvider.notifier).updateAutoLogout(
                        value, 
                        privacyState.autoLogoutMinutes,
                      );
                    },
                  ),
                  if (privacyState.autoLogoutEnabled) ...[
                    const SizedBox(height: 16),
                    _buildAutoLogoutSlider(privacyState.autoLogoutMinutes),
                  ],
                  const SizedBox(height: 16),
                  _buildSettingSwitch(
                    title: 'Data Masking',
                    subtitle: 'Hide sensitive information in app',
                    value: privacyState.dataMaskingEnabled,
                    onChanged: (value) {
                      ref.read(privacyProvider.notifier).updateDataMasking(value);
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Reset Settings
          Card(
            color: Colors.orange.shade50,
            child: ListTile(
              leading: Icon(Icons.restore, color: Colors.orange.shade700),
              title: const Text(
                'Reset to Defaults',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text('Reset all settings to their default values'),
              trailing: IconButton(
                icon: Icon(Icons.restore, color: Colors.orange.shade700),
                onPressed: _showResetConfirmation,
              ),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildThemeSelector(AppThemeMode currentTheme) {
    return Column(
      children: AppThemeMode.values.map((theme) => 
        RadioListTile<AppThemeMode>(
          title: Text(_getThemeName(theme)),
          subtitle: Text(_getThemeDescription(theme)),
          value: theme,
          groupValue: currentTheme,
          onChanged: (AppThemeMode? value) {
            if (value != null) {
              ref.read(themeProvider.notifier).setTheme(value);
            }
          },
        )
      ).toList(),
    );
  }

  Widget _buildSettingSwitch({
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return SwitchListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _buildAutoLogoutSlider(int minutes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Auto logout after $minutes minutes',
          style: const TextStyle(fontSize: 14),
        ),
        const SizedBox(height: 8),
        Slider(
          value: minutes.toDouble(),
          min: 1,
          max: 60,
          divisions: 59,
          label: '$minutes minutes',
          onChanged: (value) {
            ref.read(privacyProvider.notifier).updateAutoLogout(
              true, 
              value.round(),
            );
          },
        ),
      ],
    );
  }

  String _getThemeName(AppThemeMode theme) {
    switch (theme) {
      case AppThemeMode.light:
        return 'Light Theme';
      case AppThemeMode.dark:
        return 'Dark Theme';
      case AppThemeMode.system:
        return 'System Default';
    }
  }

  String _getThemeDescription(AppThemeMode theme) {
    switch (theme) {
      case AppThemeMode.light:
        return 'Always use light appearance';
      case AppThemeMode.dark:
        return 'Always use dark appearance';
      case AppThemeMode.system:
        return 'Follow system theme settings';
    }
  }

  String _getGestureSettingTitle(String key) {
    switch (key) {
      case 'swipe_navigation':
        return 'Swipe Navigation';
      case 'double_tap_actions':
        return 'Double Tap Actions';
      case 'long_press_preview':
        return 'Long Press Preview';
      default:
        return key;
    }
  }

  String _getGestureSettingDescription(String key) {
    switch (key) {
      case 'swipe_navigation':
        return 'Navigate between screens with swipe gestures';
      case 'double_tap_actions':
        return 'Enable double tap for quick actions';
      case 'long_press_preview':
        return 'Show preview on long press';
      default:
        return '';
    }
  }

  String _getAnimationSettingTitle(String key) {
    switch (key) {
      case 'page_transitions':
        return 'Page Transitions';
      case 'micro_animations':
        return 'Micro-animations';
      case 'reduce_motion':
        return 'Reduce Motion';
      default:
        return key;
    }
  }

  String _getAnimationSettingDescription(String key) {
    switch (key) {
      case 'page_transitions':
        return 'Animated transitions between screens';
      case 'micro_animations':
        return 'Small animations for better UX';
      case 'reduce_motion':
        return 'Reduce animations for accessibility';
      default:
        return '';
    }
  }

  void _showResetConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Settings'),
        content: const Text('Are you sure you want to reset all settings to their default values?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              _resetAllSettings();
              Navigator.pop(context);
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  void _resetAllSettings() {
    // Reset theme to system default
    ref.read(themeProvider.notifier).setTheme(AppThemeMode.system);
    
    // Reset privacy settings
    ref.read(privacyProvider.notifier).updateAutoLogout(true, 30);
    ref.read(privacyProvider.notifier).updateDataMasking(true);
    
    // Reset local settings
    setState(() {
      _gestureSettings.updateAll((key, value) => 
        key == 'swipe_navigation' || key == 'long_press_preview'
      );
      _animationSettings.updateAll((key, value) => 
        key != 'reduce_motion'
      );
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Settings reset to defaults')),
    );
  }
}