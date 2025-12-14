import 'package:flutter/foundation.dart';

class PerformanceReport {
  static final Map<String, dynamic> _metrics = {};
  
  static void trackMetric(String category, String name, dynamic value) {
    final key = '$category.$name';
    _metrics[key] = value;
  }
  
  static void incrementCounter(String category, String name, [int amount = 1]) {
    final key = '$category.$name';
    final current = _metrics[key] ?? 0;
    _metrics[key] = current + amount;
  }
  
  static void recordTiming(String category, String name, Duration duration) {
    final key = '$category.$name';
    _metrics[key] = duration.inMilliseconds;
  }
  
  static void printReport() {
    if (!kDebugMode) return;
    
    debugPrint('📊 === PERFORMANCE METRICS REPORT ===');
    _metrics.forEach((key, value) {
      debugPrint('   $key: $value');
    });
    debugPrint('📊 ==================================');
  }
  
  static Map<String, dynamic> getMetrics() {
    return Map.from(_metrics);
  }
  
  static void clear() {
    _metrics.clear();
  }
}

class AppLifecycleTracker {
  static DateTime? _appStartTime;
  static DateTime? _lastInteraction;
  static int _screenViews = 0;
  
  static void trackAppStart() {
    _appStartTime = DateTime.now();
    PerformanceReport.trackMetric('app', 'start_time', _appStartTime!.toIso8601String());
  }
  
  static void trackScreenView(String screenName) {
    _screenViews++;
    PerformanceReport.incrementCounter('navigation', 'screen_views');
    PerformanceReport.trackMetric('navigation', 'last_screen', screenName);
  }
  
  static void trackUserInteraction() {
    _lastInteraction = DateTime.now();
  }
  
  static void generateSessionReport() {
    if (_appStartTime == null) return;
    
    final sessionDuration = DateTime.now().difference(_appStartTime!);
    PerformanceReport.recordTiming('session', 'duration', sessionDuration);
    PerformanceReport.trackMetric('session', 'screen_views', _screenViews);
    
    print('🕒 Session Duration: ${sessionDuration.inSeconds} seconds');
    print('👀 Screen Views: $_screenViews');
  }
}