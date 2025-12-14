class PerformanceConfig {
  // Image caching
  static const int imageCacheMaxSize = 100; // Number of images to cache
  static const Duration imageCacheTimeout = Duration(hours: 24);
  
  // API caching
  static const Duration apiCacheDuration = Duration(minutes: 5);
  static const int maxApiCacheSize = 50;
  
  // List optimization
  static const int defaultPageSize = 20;
  static const int maxConcurrentRequests = 3;
  
  // Memory management
  static const int maxCachedItems = 100;
  static const Duration cacheCleanupInterval = Duration(minutes: 10);
  
  // Build optimization
  static const bool enablePrecompiledShaders = true;
  static const bool enableSkSL = true;
  
  // Network optimization
  static const int connectionTimeout = 30; // seconds
  static const int receiveTimeout = 30; // seconds
  static const bool enableHttp2 = true;
}

class BuildFlavors {
  static const String development = 'development';
  static const String staging = 'staging';
  static const String production = 'production';
  
  static String get current {
    // This would be set during build
    const String flavor = String.fromEnvironment('FLAVOR', defaultValue: development);
    return flavor;
  }
  
  static bool get isProduction => current == production;
  static bool get isDevelopment => current == development;
  static bool get isStaging => current == staging;
}