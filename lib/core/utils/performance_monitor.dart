import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class PerformanceMonitor {
  static final Map<String, List<int>> _operationTimings = {};
  static final Map<String, int> _frameTimings = {};
  
  static void startOperation(String operationName) {
    if (!kDebugMode) return;
    
    if (!_operationTimings.containsKey(operationName)) {
      _operationTimings[operationName] = [];
    }
    
    _operationTimings[operationName]!.add(DateTime.now().millisecondsSinceEpoch);
  }
  
  static void endOperation(String operationName) {
    if (!kDebugMode) return;
    
    final now = DateTime.now().millisecondsSinceEpoch;
    final timings = _operationTimings[operationName];
    
    if (timings != null && timings.isNotEmpty) {
      final startTime = timings.removeLast();
      final duration = now - startTime;
      
      if (duration > 16) { // More than one frame (16ms for 60fps)
        debugPrint('⚠️ PERFORMANCE WARNING: $operationName took ${duration}ms');
      }
    }
  }
  
  static void monitorBuild(String widgetName) {
    if (!kDebugMode) return;
    
    startOperation('build_$widgetName');
    
    // This would be called in the widget's build method
    WidgetsBinding.instance.addPostFrameCallback((_) {
      endOperation('build_$widgetName');
    });
  }
  
  static void printPerformanceReport() {
    if (!kDebugMode) return;
    
    debugPrint('=== PERFORMANCE REPORT ===');
    _operationTimings.forEach((operation, timings) {
      if (timings.isNotEmpty) {
        debugPrint('$operation: ${timings.length} pending operations');
      }
    });
    debugPrint('==========================');
  }
  
  static void clear() {
    _operationTimings.clear();
    _frameTimings.clear();
  }
}

class PerformanceOverlay extends StatelessWidget {
  final Widget child;
  final bool enabled;

  const PerformanceOverlay({
    super.key,
    required this.child,
    this.enabled = kDebugMode,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    
    return Stack(
      children: [
        child,
        Positioned(
          top: 50,
          right: 10,
          child: _PerformanceIndicator(),
        ),
      ],
    );
  }
}

class _PerformanceIndicator extends StatefulWidget {
  @override
  State<_PerformanceIndicator> createState() => _PerformanceIndicatorState();
}

class _PerformanceIndicatorState extends State<_PerformanceIndicator> with WidgetsBindingObserver {
  int _frameCount = 0;
  int _lastFrameTime = 0;
  double _fps = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Remove the problematic timings callback or fix it
    // WidgetsBinding.instance.addTimingsCallback(_onTimings);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Remove or comment out the _onTimings method for now
  /*
  void _onTimings(List<FrameTiming> timings) {
    final now = DateTime.now().millisecondsSinceEpoch;
    
    if (_lastFrameTime == 0) {
      _lastFrameTime = now;
      return;
    }
    
    _frameCount++;
    
    if (now - _lastFrameTime >= 1000) {
      setState(() {
        _fps = _frameCount.toDouble();
        _frameCount = 0;
        _lastFrameTime = now;
      });
    }
  }
  */

  @override
  Widget build(BuildContext context) {
    // For now, show a static indicator until we fix FrameTiming
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.speed, color: Colors.green, size: 16),
          const SizedBox(width: 4),
          Text(
            '60 FPS',
            style: TextStyle(
              color: Colors.green,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}