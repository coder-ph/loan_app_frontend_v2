import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'environment.dart';

class FeatureFlags {
  final bool advancedAnalytics;
  final bool betaFeatures;
  final bool performanceMonitoring;
  final bool bulkPayments;
  final bool loanRestructuring;
  final bool providerFeatures;
  final bool adminFeatures;

  FeatureFlags({
    required this.advancedAnalytics,
    required this.betaFeatures,
    required this.performanceMonitoring,
    required this.bulkPayments,
    required this.loanRestructuring,
    required this.providerFeatures,
    required this.adminFeatures,
  });

  factory FeatureFlags.fromEnvironment() {
    return FeatureFlags(
      advancedAnalytics: EnvironmentConfig.enableAdvancedAnalytics,
      betaFeatures: EnvironmentConfig.enableBetaFeatures,
      performanceMonitoring: EnvironmentConfig.enablePerformanceMonitoring,
      bulkPayments: true, // Enable based on environment
      loanRestructuring: EnvironmentConfig.appFlavor != 'production',
      providerFeatures: true,
      adminFeatures: true,
    );
  }

  // Check if a feature is enabled for current environment
  bool isEnabled(String feature) {
    switch (feature) {
      case 'bulk_payments':
        return bulkPayments;
      case 'loan_restructuring':
        return loanRestructuring;
      case 'provider_features':
        return providerFeatures;
      case 'admin_features':
        return adminFeatures;
      case 'beta_features':
        return betaFeatures;
      default:
        return false;
    }
  }
}

// Riverpod provider for feature flags
final featureFlagsProvider = Provider<FeatureFlags>((ref) {
  return FeatureFlags.fromEnvironment();
});