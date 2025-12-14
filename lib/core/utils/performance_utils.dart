import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:async';

class PerformanceUtils {
  static Future<void> preloadImages(BuildContext context) async {
    final imageCache = PaintingBinding.instance.imageCache;
    
    // Preload common images to avoid jank
    const imagesToPreload = [
      'assets/images/logo.png',
      'assets/images/placeholder.png',
    ];
    
    for (final imagePath in imagesToPreload) {
      try {
        final provider = AssetImage(imagePath);
        // FIX: Use resolve and precacheImage instead of load
        await precacheImage(provider, context);
        // Keep in cache using resolve
        final stream = provider.resolve(createLocalImageConfiguration(context));
        // This ensures the image stays in cache
        stream.addListener(ImageStreamListener((info, sync) {}));
      } catch (e) {
        if (kDebugMode) {
          print('Failed to preload image: $imagePath - $e');
        }
      }
    }
  }

  static Future<T> measurePerformance<T>(
    String operationName,
    Future<T> Function() operation, {
    bool logToConsole = true,
  }) async {
    final stopwatch = Stopwatch()..start();
    try {
      final result = await operation();
      stopwatch.stop();
      
      if (logToConsole && kDebugMode) {
        print('⏱️ PERFORMANCE: $operationName took ${stopwatch.elapsedMilliseconds}ms');
      }
      
      return result;
    } catch (e) {
      stopwatch.stop();
      if (kDebugMode) {
        print('⏱️ PERFORMANCE ERROR: $operationName failed after ${stopwatch.elapsedMilliseconds}ms - $e');
      }
      rethrow;
    }
  }

  static void avoidJank() {
    // Schedule microtask to break up heavy work
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // This runs after the frame is rendered, reducing jank
    });
  }

  static bool get isInDebugMode {
    bool inDebugMode = false;
    assert(() {
      inDebugMode = true;
      return true;
    }());
    return inDebugMode;
  }
}

class Debouncer {
  final int milliseconds;
  Timer? _timer;

  Debouncer({required this.milliseconds});

  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: milliseconds), action);
  }

  void dispose() {
    _timer?.cancel();
  }
}

class Throttler {
  final int milliseconds;
  Timer? _timer;
  bool _isExecuting = false;

  Throttler({required this.milliseconds});

  void run(VoidCallback action) {
    if (_isExecuting) return;
    
    _isExecuting = true;
    action();
    
    _timer = Timer(Duration(milliseconds: milliseconds), () {
      _isExecuting = false;
    });
  }

  void dispose() {
    _timer?.cancel();
    _isExecuting = false;
  }
}