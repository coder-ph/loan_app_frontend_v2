import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:loan_app/shared/services/api_service.dart';
import 'package:loan_app/shared/models/auth_response.dart';
import 'package:loan_app/shared/models/user_model.dart';

class AuthState {
  final UserModel? user;
  final bool isLoading;
  final String? error;
  final AuthErrorType? errorType;
  final String? forgotPasswordEmail; // Track email for forgot password flow
  final bool isCodeSent; // Track if code has been sent
  final bool isCodeVerified; // Track if code has been verified

  AuthState({
    this.user,
    this.isLoading = false,
    this.error,
    this.errorType,
    this.forgotPasswordEmail,
    this.isCodeSent = false,
    this.isCodeVerified = false,
  });

  AuthState copyWith({
    UserModel? user,
    bool? isLoading,
    String? error,
    AuthErrorType? errorType,
    String? forgotPasswordEmail,
    bool? isCodeSent,
    bool? isCodeVerified,
  }) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      errorType: errorType ?? this.errorType,
      forgotPasswordEmail: forgotPasswordEmail ?? this.forgotPasswordEmail,
      isCodeSent: isCodeSent ?? this.isCodeSent,
      isCodeVerified: isCodeVerified ?? this.isCodeVerified,
    );
  }

  bool get isAuthenticated => user != null;
}

enum AuthErrorType {
  invalidCredentials,
  userNotFound,
  networkError,
  serverError,
  unknownError,
  invalidCode,
  codeExpired,
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    return AuthState();
  }

  // ------------------------------------------------------------
  // FORGOT PASSWORD - REQUEST CODE
  // ------------------------------------------------------------
  Future<bool> requestPasswordResetCode(String email) async {
    state = state.copyWith(
      isLoading: true,
      error: null,
      errorType: null,
    );

    try {
      final response = await ApiService.post('/auth/forgot-password', data: {
        'email': email,
      });

      if (response.data['success'] == true) {
        state = state.copyWith(
          isLoading: false,
          forgotPasswordEmail: email,
          isCodeSent: true,
        );
        return true;
      } else {
        final errorMessage = response.data['message'] ?? 'Failed to send reset code';
        final errorType = _determineErrorType(errorMessage, response.statusCode);

        state = state.copyWith(
          error: errorMessage,
          errorType: errorType,
          isLoading: false,
        );
        return false;
      }
    } catch (error) {
      final errorType = _handleException(error);
      String errorMessage;

      switch (errorType) {
        case AuthErrorType.userNotFound:
          errorMessage = 'No account found with this email.';
          break;
        case AuthErrorType.networkError:
          errorMessage = 'Network error. Please check your connection.';
          break;
        case AuthErrorType.serverError:
          errorMessage = 'Server error. Please try again later.';
          break;
        default:
          errorMessage = 'Failed to send reset code. Please try again.';
      }

      state = state.copyWith(
        error: errorMessage,
        errorType: errorType,
        isLoading: false,
      );

      return false;
    }
  }

  // ------------------------------------------------------------
  // VERIFY RESET CODE
  // ------------------------------------------------------------
  Future<bool> verifyResetCode(String code) async {
    state = state.copyWith(
      isLoading: true,
      error: null,
      errorType: null,
    );

    try {
      final response = await ApiService.post('/auth/verify-reset-code', data: {
        'email': state.forgotPasswordEmail,
        'code': code,
      });

      if (response.data['success'] == true) {
        state = state.copyWith(
          isLoading: false,
          isCodeVerified: true,
        );
        return true;
      } else {
        final errorMessage = response.data['message'] ?? 'Invalid verification code';
        final errorType = _determineCodeErrorType(errorMessage);

        state = state.copyWith(
          error: errorMessage,
          errorType: errorType,
          isLoading: false,
        );
        return false;
      }
    } catch (error) {
      final errorType = _handleException(error);
      String errorMessage;

      switch (errorType) {
        case AuthErrorType.invalidCode:
          errorMessage = 'Invalid verification code.';
          break;
        case AuthErrorType.codeExpired:
          errorMessage = 'Verification code has expired. Please request a new one.';
          break;
        case AuthErrorType.networkError:
          errorMessage = 'Network error. Please check your connection.';
          break;
        default:
          errorMessage = 'Failed to verify code. Please try again.';
      }

      state = state.copyWith(
        error: errorMessage,
        errorType: errorType,
        isLoading: false,
      );

      return false;
    }
  }

  // ------------------------------------------------------------
  // RESET PASSWORD
  // ------------------------------------------------------------
  Future<bool> resetPassword(String newPassword) async {
    state = state.copyWith(
      isLoading: true,
      error: null,
      errorType: null,
    );

    try {
      final response = await ApiService.post('/auth/reset-password', data: {
        'email': state.forgotPasswordEmail,
        'newPassword': newPassword,
      });

      if (response.data['success'] == true) {
        // Reset the forgot password state
        state = state.copyWith(
          isLoading: false,
          forgotPasswordEmail: null,
          isCodeSent: false,
          isCodeVerified: false,
        );
        return true;
      } else {
        final errorMessage = response.data['message'] ?? 'Failed to reset password';

        state = state.copyWith(
          error: errorMessage,
          isLoading: false,
        );
        return false;
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Failed to reset password. Please try again.',
        isLoading: false,
      );
      return false;
    }
  }

  // ------------------------------------------------------------
  // RESET FORGOT PASSWORD FLOW
  // ------------------------------------------------------------
  void resetForgotPasswordFlow() {
    state = state.copyWith(
      forgotPasswordEmail: null,
      isCodeSent: false,
      isCodeVerified: false,
      error: null,
      errorType: null,
    );
  }

  // ------------------------------------------------------------
  // DETERMINE CODE ERROR TYPE
  // ------------------------------------------------------------
  AuthErrorType _determineCodeErrorType(String message) {
    final msg = message.toLowerCase();

    if (msg.contains('invalid') || msg.contains('wrong') || msg.contains('incorrect')) {
      return AuthErrorType.invalidCode;
    }

    if (msg.contains('expired') || msg.contains('timeout') || msg.contains('timed out')) {
      return AuthErrorType.codeExpired;
    }

    return AuthErrorType.unknownError;
  }

  // ------------------------------------------------------------
  // EXISTING METHODS (keep them as they are)
  // ------------------------------------------------------------
  Future<bool> login({required String email, required String password}) async {
  // Reset any previous errors
  state = state.copyWith(
    isLoading: true,
    error: null,
    errorType: null,
  );

  try {
    final response = await ApiService.post('/auth/login', data: {
      'email': email,
      'password': password,
    });

    if (response.data['success'] == true) {
      final authResponse = AuthResponse.fromJson(response.data['data']);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', authResponse.token);
      await prefs.setString('user_data', json.encode({
        'id': authResponse.user.id,
        'email': authResponse.user.email,
        'firstName': authResponse.user.firstName,
        'lastName': authResponse.user.lastName,
        'phone': authResponse.user.phone,
        'role': authResponse.user.role,
        'createdAt': authResponse.user.createdAt.toIso8601String(),
        'updatedAt': authResponse.user.updatedAt.toIso8601String(),
      }));

      // IMPORTANT: Update state BEFORE navigation
      state = state.copyWith(
        user: authResponse.user,
        isLoading: false,
      );
      
      // Small delay to ensure state is updated
      await Future.delayed(const Duration(milliseconds: 50));
      
      return true;
    } else {
      final errorMessage = response.data['message'] ?? 'Login failed';
      final errorType = _determineErrorType(errorMessage, response.statusCode);

      state = state.copyWith(
        error: errorMessage,
        errorType: errorType,
        isLoading: false,
      );
      return false;
    }
  } catch (error) {
    final errorType = _handleException(error);
    String errorMessage;

    switch (errorType) {
      case AuthErrorType.invalidCredentials:
        errorMessage = 'Wrong email or password. Please try again.';
        break;
      case AuthErrorType.userNotFound:
        errorMessage = 'No account found with this email.';
        break;
      case AuthErrorType.networkError:
        errorMessage = 'Network error. Please check your connection.';
        break;
      case AuthErrorType.serverError:
        errorMessage = 'Server error. Please try again later.';
        break;
      default:
        errorMessage = 'An unexpected error occurred. Please try again.';
    }

    state = state.copyWith(
      error: errorMessage,
      errorType: errorType,
      isLoading: false,
    );

    return false;
  }
}

  AuthErrorType _determineErrorType(String message, int? statusCode) {
    final msg = message.toLowerCase();

    if (msg.contains('invalid credentials') ||
        msg.contains('wrong password') ||
        msg.contains('incorrect password')) {
      return AuthErrorType.invalidCredentials;
    }

    if (msg.contains('user not found') ||
        msg.contains('email not found') ||
        msg.contains('no user found')) {
      return AuthErrorType.userNotFound;
    }

    if (statusCode != null && statusCode >= 500) {
      return AuthErrorType.serverError;
    }

    return AuthErrorType.unknownError;
  }

  AuthErrorType _handleException(dynamic error) {
    if (error is DioError) {
      if (error.response?.statusCode == 401) {
        return AuthErrorType.invalidCredentials;
      }
      
      if (error.response?.statusCode == 404) {
        final path = error.requestOptions.path.toLowerCase();
        if (path.contains('auth') || path.contains('user')) {
          return AuthErrorType.userNotFound;
        }
      }

      if (error.type == DioErrorType.connectionTimeout ||
          error.type == DioErrorType.receiveTimeout ||
          error.type == DioErrorType.sendTimeout ||
          error.type == DioErrorType.unknown) {
        return AuthErrorType.networkError;
      }

      if (error.response?.statusCode != null &&
          error.response!.statusCode! >= 500) {
        return AuthErrorType.serverError;
      }
    }

    return AuthErrorType.unknownError;
  }

  Future<bool> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await ApiService.post('/auth/register', data: {
        'email': email,
        'password': password,
        'firstName': firstName,
        'lastName': lastName,
        'phone': phone,
        'role': 'BORROWER',
      });

      if (response.data['success'] == true) {
        final loginSuccess = await login(email: email, password: password);
        
        if (!loginSuccess) {
          state = state.copyWith(
            error: 'Registration successful. Please try logging in.',
            isLoading: false,
          );
          return false;
        }
        
        return true;
      } else {
        final errorMessage = response.data['message'] ?? 'Registration failed';

        state = state.copyWith(
          error: errorMessage,
          isLoading: false,
        );

        return false;
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Registration failed: $error',
        isLoading: false,
      );
      return false;
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_data');

    state = AuthState();
  }

  Future<void> loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    final token = prefs.getString('auth_token');

    if (userData != null && token != null) {
      try {
        final map = json.decode(userData);

        final user = UserModel(
          id: map['id'],
          email: map['email'],
          firstName: map['firstName'],
          lastName: map['lastName'],
          phone: map['phone'],
          role: map['role'],
          createdAt: DateTime.parse(map['createdAt']),
          updatedAt: DateTime.parse(map['updatedAt']),
        );

        state = state.copyWith(user: user);
      } catch (e) {
        await logout();
      }
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(() {
  return AuthNotifier();
});