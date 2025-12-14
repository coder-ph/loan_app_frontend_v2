import 'package:flutter_dotenv/flutter_dotenv.dart'; // ADD THIS IMPORT

class EnvironmentConfig {
  // App flavors
  static const String appFlavor = String.fromEnvironment('APP_FLAVOR', defaultValue: 'development');
  
  // API URLs for different environments - FIXED TO USE .env
  static String get baseUrl {
    // First try to get from .env file
    final envApiUrl = dotenv.get('apiBaseUrl', fallback: '');
    if (envApiUrl.isNotEmpty) {
      return envApiUrl;
    }
    
    // Fallback to flavor-based URLs if .env is not set
    switch (appFlavor) {
      case 'production':
        return 'https://loan-app-backend-irqs.onrender.com/api';
      case 'staging':
        return 'https://loan-app-backend-irqs.onrender.com/api';
      case 'development':
      default:
        return 'https://loan-app-backend-irqs.onrender.com/api'; 
    }
  }
  
  // Feature flags
  static const bool enableAdvancedAnalytics = bool.fromEnvironment('ENABLE_ADVANCED_ANALYTICS', defaultValue: false);
  static const bool enableBetaFeatures = bool.fromEnvironment('ENABLE_BETA_FEATURES', defaultValue: false);
  static const bool enablePerformanceMonitoring = bool.fromEnvironment('ENABLE_PERFORMANCE_MONITORING', defaultValue: true);
  
  // Build information
  static const String buildName = String.fromEnvironment('BUILD_NAME', defaultValue: 'dev');
  static const String buildNumber = String.fromEnvironment('BUILD_NUMBER', defaultValue: '1');
  

}