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
      _checkAutoLogout();
    }
  }

  Future<void> _initializeApp() async {
    await PerformanceUtils.measurePerformance(
      'App Initialization',
      () async {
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
      routerConfig: router, // This should now work with the exported router
      debugShowCheckedModeBanner: false,
      
      // Performance optimizations
      builder: (context, child) {
        // Preload images when app starts (commented out since assets don't exist)
        WidgetsBinding.instance.addPostFrameCallback((_) {
          // PerformanceUtils.preloadImages(context); // Uncomment when you have assets
        });
        
        return child ?? const SizedBox();
      },
    );
  }
}