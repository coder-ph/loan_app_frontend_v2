import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/input_field.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/auth/presentation/providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  void _login() async {
  if (_formKey.currentState!.validate()) {
    final success = await ref.read(authProvider.notifier).login(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

    if (success && mounted) {
      // Wait for auth state to update
      await Future.delayed(const Duration(milliseconds: 100));
      
      // Get user role and navigate accordingly
      final authState = ref.read(authProvider);
      if (authState.user != null) {
        final userRole = authState.user!.role;
        
        // Let router handle redirection by going to root
        context.go('/');
      }
    }
  }
}

  void _navigateToRegister() {
    context.push('/register');
  }

  void _navigateToForgotPassword() {
    context.push('/forgot-password');
  }

  String _getErrorMessage(AuthErrorType? errorType) {
    switch (errorType) {
      case AuthErrorType.invalidCredentials:
        return 'Incorrect email or password. Please try again.';
      case AuthErrorType.userNotFound:
        return 'No account found with this email. Please sign up.';
      case AuthErrorType.networkError:
        return 'Network connection error. Please check your internet.';
      case AuthErrorType.serverError:
        return 'Server is temporarily unavailable. Please try again later.';
      case AuthErrorType.unknownError:
        return 'An unexpected error occurred. Please try again.';
      default:
        return '';
    }
  }

  Widget? _getErrorActionButton(AuthErrorType? errorType) {
    switch (errorType) {
      case AuthErrorType.userNotFound:
        return TextButton(
          onPressed: _navigateToRegister,
          child: const Text('Sign Up Now'),
        );
      case AuthErrorType.invalidCredentials:
        return TextButton(
          onPressed: _navigateToForgotPassword,
          child: const Text('Forgot Password?'),
        );
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              Text(
                'Welcome Back',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Sign in to your account',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              
              
              if (authState.error != null) ...[
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _getErrorColor(authState.errorType),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getErrorTitle(authState.errorType),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _getErrorMessage(authState.errorType),
                        style: const TextStyle(
                          color: Colors.white,
                        ),
                      ),
                      if (_getErrorActionButton(authState.errorType) != null) ...[
                        const SizedBox(height: 12),
                        _getErrorActionButton(authState.errorType)!,
                      ],
                    ],
                  ),
                ),
              ],
              
              const SizedBox(height: 24),
              InputField(
                label: 'Email',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your email';
                  }
                  if (!value.contains('@')) {
                    return 'Please enter a valid email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              InputField(
                label: 'Password',
                controller: _passwordController,
                obscureText: _obscurePassword,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your password';
                  }
                  if (value.length < 6) {
                    return 'Password must be at least 6 characters';
                  }
                  return null;
                },
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                text: 'Sign In',
                onPressed: _login,
                isLoading: authState.isLoading,
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _navigateToForgotPassword,
                child: const Text('Forgot Password?'),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Don't have an account?"),
                  TextButton(
                    onPressed: _navigateToRegister,
                    child: const Text('Sign Up'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getErrorColor(AuthErrorType? errorType) {
    switch (errorType) {
      case AuthErrorType.userNotFound:
        return Colors.orange.shade800; 
      case AuthErrorType.invalidCredentials:
        return Colors.red.shade600; 
      case AuthErrorType.networkError:
        return Colors.blue.shade600; 
      case AuthErrorType.serverError:
        return Colors.purple.shade600; 
      default:
        return Colors.red.shade600;
    }
  }

  String _getErrorTitle(AuthErrorType? errorType) {
    switch (errorType) {
      case AuthErrorType.invalidCredentials:
        return 'Invalid Credentials';
      case AuthErrorType.userNotFound:
        return 'Account Not Found';
      case AuthErrorType.networkError:
        return 'Connection Issue';
      case AuthErrorType.serverError:
        return 'Server Error';
      case AuthErrorType.unknownError:
        return 'Error';
      default:
        return 'Error';
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}