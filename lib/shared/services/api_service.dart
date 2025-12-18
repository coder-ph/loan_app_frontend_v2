import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:loan_app/core/constants/app_constants.dart';
import 'package:loan_app/core/utils/audit_logger.dart';
import 'package:loan_app/core/utils/security_utils.dart';

class ApiService {
  static final Dio _dio = Dio(BaseOptions(
    baseUrl: AppConstants.apiBaseUrl, 
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
  ));

  // Rate limiting cache - ONLY for sensitive endpoints
  static final Map<String, RateLimitInfo> _rateLimitCache = {};

  // Define which endpoints should have rate limiting
  static final List<String> _rateLimitedPaths = [
    '/auth/login',
    '/auth/register',
    '/auth/forgot-password',
    '/auth/verify-reset-code',
    '/auth/reset-password',
    '/users/password', // If you have password change endpoints
  ];

  static void initialize() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final path = options.path;
        
        // Check rate limiting ONLY for sensitive endpoints
        if (_shouldRateLimit(path) && _rateLimitCache.containsKey(path)) {
          final now = DateTime.now();
          final rateLimitInfo = _rateLimitCache[path]!;
          
          if (now.isBefore(rateLimitInfo.resetTime)) {
            // If we're still in rate limit period, delay the request
            final waitDuration = rateLimitInfo.resetTime.difference(now);
            print('⏳ Rate limited: Delaying $path request by ${waitDuration.inSeconds}s');
            await Future.delayed(waitDuration);
            // Clear after waiting
            _rateLimitCache.remove(path);
          }
        }

        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString(AppConstants.authTokenKey); 
        
        // Add security headers
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        options.headers['Content-Type'] = 'application/json';
        options.headers['User-Agent'] = '${AppConstants.appName}/${AppConstants.appVersion}';
        options.headers['X-Request-ID'] = SecurityUtils.generateSessionId();
        
        // Log sensitive requests
        if (_isSensitiveRequest(options.method, options.path)) {
          await AuditLogger.logSecurityEvent(
            eventType: 'SENSITIVE_API_REQUEST',
            description: '${options.method} ${options.path}',
            metadata: {
              'method': options.method,
              'path': options.path,
              'timestamp': DateTime.now().toIso8601String(),
            },
          );
        }
        
        print('🚀 API Request: ${options.method} ${options.path}');
        return handler.next(options);
      },
      onResponse: (response, handler) {
        print('✅ API Response: ${response.statusCode} ${response.requestOptions.path}');
        
        // Check for rate limit headers ONLY on sensitive endpoints
        final path = response.requestOptions.path;
        if (_shouldRateLimit(path)) {
          _handleRateLimitHeaders(response.headers, path);
        }
        
        return handler.next(response);
      },
      onError: (error, handler) async {
        print('❌ API Error: ${error.response?.statusCode} ${error.requestOptions.path}');
        print('Error: ${error.message}');
        
        // Check for rate limit headers ONLY on sensitive endpoints
        final path = error.requestOptions.path;
        if (error.response != null && _shouldRateLimit(path)) {
          _handleRateLimitHeaders(error.response!.headers, path);
        }
        
        // Log security-related errors
        if (error.response?.statusCode == 401) {
          await AuditLogger.logSecurityEvent(
            eventType: 'UNAUTHORIZED_API_ACCESS',
            description: '401 Unauthorized for ${error.requestOptions.path}',
          );
          
          // Token expired, clear storage and redirect to login
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove('auth_token');
          await prefs.remove('user_data');
        }
        
        if (error.response?.statusCode == 403) {
          await AuditLogger.logSecurityEvent(
            eventType: 'FORBIDDEN_API_ACCESS',
            description: '403 Forbidden for ${error.requestOptions.path}',
          );
        }
        
        if (error.response?.statusCode == 429) {
          await AuditLogger.logSecurityEvent(
            eventType: 'RATE_LIMIT_EXCEEDED',
            description: '429 Rate limit exceeded for ${error.requestOptions.path}',
          );
        }
        
        return handler.next(error);
      },
    ));
  }

  // Helper to check if a path should be rate limited
  static bool _shouldRateLimit(String path) {
    return _rateLimitedPaths.any((rateLimitedPath) => path.startsWith(rateLimitedPath));
  }

  // Rest of your methods remain the same, but with selective retry logic...

  // Add this method to your ApiService class
static Future<Response> getUnreadNotificationCount() async {
  try {
    return await get('/notifications/unread-count');
  } catch (e) {
    rethrow;
  }
}

// Add patch method (after the put method)
static Future<Response> patch(
  String path, {
  dynamic data,
  Options? options,
  int maxRetries = 2,
}) async {
  int attempt = 0;
  
  while (attempt < maxRetries) {
    try {
      final sanitizedData = _sanitizeRequestData(data);
      return await _dio.patch(
        path,
        data: sanitizedData,
        options: options,
      );
    } on DioException catch (e) {
      attempt++;
      
      if (e.response?.statusCode != null && 
          e.response!.statusCode! >= 400 && 
          e.response!.statusCode! < 500 &&
          e.response!.statusCode != 429) {
        rethrow;
      }
      
      if (e.response?.statusCode == 429) {
        final retryAfter = e.response?.headers.value('Retry-After');
        final delaySeconds = retryAfter != null 
          ? int.tryParse(retryAfter) ?? 5 * attempt 
          : 5 * attempt;
        
        await Future.delayed(Duration(seconds: delaySeconds));
      } else if (e.response?.statusCode == 500) {
        await Future.delayed(Duration(seconds: 2 * attempt));
      } else if (e.type == DioExceptionType.connectionTimeout ||
                 e.type == DioExceptionType.receiveTimeout ||
                 e.type == DioExceptionType.sendTimeout ||
                 e.type == DioExceptionType.connectionError) {
        await Future.delayed(Duration(seconds: 2 * attempt));
      } else {
        rethrow;
      }
      
      if (attempt == maxRetries) {
        rethrow;
      }
    }
  }
  
  throw Exception('Max retries exceeded');
}

// Add delete method (after patch method)
static Future<Response> delete(
  String path, {
  Options? options,
  int maxRetries = 2,
}) async {
  int attempt = 0;
  
  while (attempt < maxRetries) {
    try {
      return await _dio.delete(
        path,
        options: options,
      );
    } on DioException catch (e) {
      attempt++;
      
      if (e.response?.statusCode != null && 
          e.response!.statusCode! >= 400 && 
          e.response!.statusCode! < 500 &&
          e.response!.statusCode != 429) {
        rethrow;
      }
      
      if (e.response?.statusCode == 429) {
        final retryAfter = e.response?.headers.value('Retry-After');
        final delaySeconds = retryAfter != null 
          ? int.tryParse(retryAfter) ?? 5 * attempt 
          : 5 * attempt;
        
        await Future.delayed(Duration(seconds: delaySeconds));
      } else if (e.response?.statusCode == 500) {
        await Future.delayed(Duration(seconds: 2 * attempt));
      } else if (e.type == DioExceptionType.connectionTimeout ||
                 e.type == DioExceptionType.receiveTimeout ||
                 e.type == DioExceptionType.sendTimeout ||
                 e.type == DioExceptionType.connectionError) {
        await Future.delayed(Duration(seconds: 2 * attempt));
      } else {
        rethrow;
      }
      
      if (attempt == maxRetries) {
        rethrow;
      }
    }
  }
  
  throw Exception('Max retries exceeded');
}

  static Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    int maxRetries = 3,
  }) async {
    int attempt = 0;
    
    while (attempt < maxRetries) {
      try {
        final response = await _dio.get(
          path,
          queryParameters: queryParameters,
          options: options,
        );
        return response;
      } on DioException catch (e) {
        attempt++;
        
        // Don't retry on client errors (except 429 which is rate limiting)
        if (e.response?.statusCode != null && 
            e.response!.statusCode! >= 400 && 
            e.response!.statusCode! < 500 &&
            e.response!.statusCode != 429) {
          rethrow;
        }
        
        // Handle rate limiting with exponential backoff (ONLY for sensitive paths)
        if (e.response?.statusCode == 429 && _shouldRateLimit(e.requestOptions.path)) {
          final retryAfter = e.response?.headers.value('Retry-After');
          final delaySeconds = retryAfter != null 
            ? int.tryParse(retryAfter) ?? 5 * attempt 
            : 5 * attempt;
          
          print('⏰ Rate limited on ${e.requestOptions.path}, retrying in ${delaySeconds}s');
          await Future.delayed(Duration(seconds: delaySeconds));
        } else if (e.response?.statusCode == 500) {
          // Server errors - exponential backoff (for all endpoints)
          await Future.delayed(Duration(seconds: 2 * attempt));
        } else if (e.type == DioExceptionType.connectionTimeout ||
                   e.type == DioExceptionType.receiveTimeout ||
                   e.type == DioExceptionType.sendTimeout ||
                   e.type == DioExceptionType.connectionError) {
          // Network/timeout errors - exponential backoff (for all endpoints)
          await Future.delayed(Duration(seconds: 2 * attempt));
        } else {
          rethrow;
        }
        
        if (attempt == maxRetries) {
          rethrow;
        }
      }
    }
    
    throw Exception('Max retries exceeded');
  }

  static Future<Response> post(
    String path, {
    dynamic data,
    Options? options,
    int maxRetries = 2, // Lower retries for POST to avoid duplicate operations
  }) async {
    int attempt = 0;
    
    while (attempt < maxRetries) {
      try {
        // Sanitize data before sending
        final sanitizedData = _sanitizeRequestData(data);
        return await _dio.post(
          path,
          data: sanitizedData,
          options: options,
        );
      } on DioException catch (e) {
        attempt++;
        
        // Don't retry on client errors (except 429)
        if (e.response?.statusCode != null && 
            e.response!.statusCode! >= 400 && 
            e.response!.statusCode! < 500 &&
            e.response!.statusCode != 429) {
          rethrow;
        }
        
        // Handle rate limiting ONLY for sensitive paths
        if (e.response?.statusCode == 429 && _shouldRateLimit(e.requestOptions.path)) {
          final retryAfter = e.response?.headers.value('Retry-After');
          final delaySeconds = retryAfter != null 
            ? int.tryParse(retryAfter) ?? 5 * attempt 
            : 5 * attempt;
          
          print('⏰ Rate limited on ${e.requestOptions.path}, retrying in ${delaySeconds}s');
          await Future.delayed(Duration(seconds: delaySeconds));
        } else if (e.response?.statusCode == 500) {
          // Server errors - exponential backoff (for all endpoints)
          await Future.delayed(Duration(seconds: 3 * attempt));
        } else if (e.type == DioExceptionType.connectionTimeout ||
                   e.type == DioExceptionType.receiveTimeout ||
                   e.type == DioExceptionType.sendTimeout ||
                   e.type == DioExceptionType.connectionError) {
          // Network/timeout errors (for all endpoints)
          await Future.delayed(Duration(seconds: 2 * attempt));
        } else {
          rethrow;
        }
        
        if (attempt == maxRetries) {
          rethrow;
        }
      }
    }
    
    throw Exception('Max retries exceeded');
  }

  // PUT, PATCH, DELETE methods - similar modifications...

  static Future<Response> put(
    String path, {
    dynamic data,
    Options? options,
    int maxRetries = 2,
  }) async {
    int attempt = 0;
    
    while (attempt < maxRetries) {
      try {
        final sanitizedData = _sanitizeRequestData(data);
        return await _dio.put(
          path,
          data: sanitizedData,
          options: options,
        );
      } on DioException catch (e) {
        attempt++;
        
        // Rate limiting check only for sensitive paths
        if (e.response?.statusCode == 429 && _shouldRateLimit(e.requestOptions.path)) {
          final retryAfter = e.response?.headers.value('Retry-After');
          final delaySeconds = retryAfter != null 
            ? int.tryParse(retryAfter) ?? 5 * attempt 
            : 5 * attempt;
          
          print('⏰ Rate limited on ${e.requestOptions.path}, retrying in ${delaySeconds}s');
          await Future.delayed(Duration(seconds: delaySeconds));
        } else if (e.response?.statusCode == 500) {
          await Future.delayed(Duration(seconds: 2 * attempt));
        } else if (e.type == DioExceptionType.connectionTimeout ||
                   e.type == DioExceptionType.receiveTimeout ||
                   e.type == DioExceptionType.sendTimeout ||
                   e.type == DioExceptionType.connectionError) {
          await Future.delayed(Duration(seconds: 2 * attempt));
        } else {
          rethrow;
        }
        
        if (attempt == maxRetries) {
          rethrow;
        }
      }
    }
    
    throw Exception('Max retries exceeded');
  }

  // PATCH and DELETE would follow same pattern...

  static bool _isSensitiveRequest(String method, String path) {
    final sensitivePaths = [
      '/auth/login',
      '/auth/register',
      '/users/password',
      '/admin/',
      '/provider/',
      '/repayments/',
    ];
    
    return sensitivePaths.any((sensitivePath) => path.contains(sensitivePath));
  }

  static dynamic _sanitizeRequestData(dynamic data) {
    if (data is Map) {
      final sanitized = <String, dynamic>{};
      data.forEach((key, value) {
        if (value is String) {
          sanitized[key] = SecurityUtils.sanitizeInput(value);
        } else {
          sanitized[key] = value;
        }
      });
      return sanitized;
    }
    return data;
  }

  // Rate limiting helper methods
  static void _handleRateLimitHeaders(Headers headers, String path) {
    if (!_shouldRateLimit(path)) return; // Only for sensitive endpoints
    
    final rateLimitRemaining = headers.value('X-RateLimit-Remaining');
    final rateLimitReset = headers.value('X-RateLimit-Reset');
    
    if (rateLimitRemaining != null && rateLimitReset != null) {
      final remaining = int.tryParse(rateLimitRemaining);
      final resetTimestamp = int.tryParse(rateLimitReset);
      
      if (remaining != null && resetTimestamp != null && remaining == 0) {
        // Rate limit exceeded, cache the reset time
        final resetTime = DateTime.fromMillisecondsSinceEpoch(resetTimestamp * 1000);
        _rateLimitCache[path] = RateLimitInfo(resetTime);
        
        print('⚠️ Rate limit exceeded for $path. Resets at $resetTime');
      }
    }
  }
}

// Helper class for rate limiting
class RateLimitInfo {
  final DateTime resetTime;
  
  RateLimitInfo(this.resetTime);
}