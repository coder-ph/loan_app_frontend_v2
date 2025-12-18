
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/config/router.dart';
import 'package:loan_app/core/providers/theme_provider.dart';
import 'package:loan_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:loan_app/shared/services/api_service.dart';
import 'package:loan_app/features/security/presentation/providers/privacy_provider.dart';
import 'package:loan_app/core/utils/audit_logger.dart';
import 'package:loan_app/core/utils/performance_utils.dart';
import 'package:loan_app/core/utils/performance_monitor.dart';
import 'package:loan_app/core/services/analytics_service.dart';
import 'package:loan_app/core/services/monitoring_service.dart';
import 'package:loan_app/core/services/session_service.dart';
import 'dart:async';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  
  // Enable performance profiling in debug mode
  if (PerformanceUtils.isInDebugMode) {
    debugPrint('🚀 Running in DEBUG mode with performance monitoring');
  }
  
  // Initialize Firebase only for mobile platforms, not desktop
  if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.android || 
                  defaultTargetPlatform == TargetPlatform.iOS)) {
    // Uncomment when you need Firebase on mobile
    // await Firebase.initializeApp();
  }
  
  await AnalyticsService.initialize();
  await MonitoringService.initialize(); 
  
  // Initialize services with performance tracking
  await PerformanceUtils.measurePerformance(
    'Service Initialization',
    () async {
      ApiService.initialize();
      
      // Load privacy settings
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
    },
  );
  
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  DateTime? _lastUserInteraction;
  SessionService? _sessionService;
  StreamSubscription? _logoutSubscription;
  StreamSubscription? _warningSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeApp();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    PerformanceMonitor.clear();
    _logoutSubscription?.cancel();
    _warningSubscription?.cancel();
    _sessionService?.dispose();
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    // Update theme when system brightness changes
    final brightness = WidgetsBinding.instance.window.platformBrightness;
    ref.read(themeProvider.notifier).updateForPlatformBrightness(brightness);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Record interaction when app comes to foreground
      _sessionService?.recordUserInteraction();
      _checkAutoLogout();
    }
  }

  Future<void> _initializeApp() async {
    await PerformanceUtils.measurePerformance(
      'App Initialization',
      () async {
        // Initialize session service
        _sessionService = SessionService();
        await _sessionService!.initialize(ref);
        
        // Set up session event listeners
        _logoutSubscription = _sessionService!.onLogoutRequired.listen((_) {
          _showLogoutDialog();
        });
        
        _warningSubscription = _sessionService!.onWarningRequired.listen((_) {
          _showWarningDialog();
        });
        
        // Load theme, user data and privacy settings in parallel
        await Future.wait([
          ref.read(themeProvider.notifier).initializeTheme(),
          ref.read(authProvider.notifier).loadUser(),
          ref.read(privacyProvider.notifier).loadPrivacySettings(),
        ]);
        
        // Log app start
        final user = ref.read(authProvider).user;
        if (user != null) {
          await AuditLogger.logSecurityEvent(
            eventType: 'APP_START',
            description: 'User started the application',
            userId: user.id,
            userRole: user.role,
          );
        }
      },
    );
  }

  void _checkAutoLogout() async {
    final privacyState = ref.read(privacyProvider);
    final authState = ref.read(authProvider);
    
    if (privacyState.autoLogoutEnabled && 
        authState.isAuthenticated && 
        _lastUserInteraction != null) {
      
      final inactiveTime = DateTime.now().difference(_lastUserInteraction!);
      final autoLogoutTime = Duration(minutes: privacyState.autoLogoutMinutes);
      
      if (inactiveTime > autoLogoutTime) {
        await AuditLogger.logSecurityEvent(
          eventType: 'AUTO_LOGOUT',
          description: 'User automatically logged out due to inactivity',
          userId: authState.user!.id,
          userRole: authState.user!.role,
        );
        
        await ref.read(authProvider.notifier).logout();
      }
    }
    
    _lastUserInteraction = DateTime.now();
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Session Expired'),
        content: const Text('Your session has expired due to inactivity. Please log in again.'),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _sessionService?.forceLogout(ref);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showWarningDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: const Text('Session About to Expire'),
        content: const Text('Your session will expire in 15 seconds due to inactivity.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _sessionService?.recordUserInteraction(); // Extend session
            },
            child: const Text('Stay Logged In'),
          ),
        ],
      ),
    );
  }

  // Wrap the app with GestureDetector to capture all user interactions
  Widget _buildAppWithInteractionTracker(Widget child) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        _sessionService?.recordUserInteraction();
      },
      onPanUpdate: (_) {
        _sessionService?.recordUserInteraction();
      },
      child: Listener(
        onPointerDown: (_) {
          _sessionService?.recordUserInteraction();
        },
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    PerformanceMonitor.monitorBuild('MyApp');
    
    final authState = ref.watch(authProvider);
    final themeState = ref.watch(themeProvider);
    final platformBrightness = MediaQuery.platformBrightnessOf(context);

    // Show optimized loading screen
    if (authState.isLoading) {
      return MaterialApp(
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Loading...',
                  style: TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return MaterialApp.router(
      title: 'LoanPro - Smart Loan Management',
      theme: AppTheme.getThemeByMode(themeState.themeMode, platformBrightness),
      routerConfig: ref.watch(routerProvider),
      debugShowCheckedModeBanner: false,
      
      // Performance optimizations
      builder: (context, child) {
        // Preload images when app starts
        WidgetsBinding.instance.addPostFrameCallback((_) {
          // PerformanceUtils.preloadImages(context);
        });
        
        // Wrap with interaction tracker
        return _buildAppWithInteractionTracker(child ?? const SizedBox());
      },
    );
  }
}
