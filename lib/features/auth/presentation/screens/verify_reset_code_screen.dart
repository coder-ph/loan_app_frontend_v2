import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/core/widgets/input_field.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:loan_app/features/auth/presentation/providers/auth_provider.dart';

class VerifyResetCodeScreen extends ConsumerStatefulWidget {
  const VerifyResetCodeScreen({super.key});

  @override
  ConsumerState<VerifyResetCodeScreen> createState() => _VerifyResetCodeScreenState();
}

class _VerifyResetCodeScreenState extends ConsumerState<VerifyResetCodeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  void _verifyCode() async {
    if (_formKey.currentState!.validate()) {
      final success = await ref.read(authProvider.notifier).verifyResetCode(
        _codeController.text.trim(),
      );

      if (success && mounted) {
        // Navigate to reset password screen
        context.push('/reset-password');
      }
    }
  }

  void _resendCode() async {
    final authState = ref.read(authProvider);
    if (authState.forgotPasswordEmail != null) {
      await ref.read(authProvider.notifier).requestPasswordResetCode(
        authState.forgotPasswordEmail!,
      );
    }
  }

  void _navigateBack() {
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final email = authState.forgotPasswordEmail ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify Code'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _navigateBack,
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              Text(
                'Enter Verification Code',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'We sent a 6-digit code to $email',
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
              
              if (authState.error != null) ...[
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _getErrorColor(authState.errorType),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _getErrorBorderColor(authState.errorType)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: _getErrorIconColor(authState.errorType)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          authState.error!,
                          style: TextStyle(color: _getErrorTextColor(authState.errorType)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              
              const SizedBox(height: 32),
              // Add hint text as a separate widget above the input field
              const Text(
                'Enter 6-digit code',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              InputField(
                label: 'Verification Code',
                controller: _codeController,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter the verification code';
                  }
                  if (value.length != 6) {
                    return 'Code must be 6 digits';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                text: 'Verify Code',
                onPressed: _verifyCode,
                isLoading: authState.isLoading,
              ),
              const SizedBox(height: 16),
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Didn't receive the code?"),
                    TextButton(
                      onPressed: _resendCode,
                      child: const Text('Resend Code'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getErrorColor(AuthErrorType? errorType) {
    switch (errorType) {
      case AuthErrorType.invalidCode:
        return Colors.red.shade50;
      case AuthErrorType.codeExpired:
        return Colors.orange.shade50;
      default:
        return Colors.red.shade50;
    }
  }

  Color _getErrorBorderColor(AuthErrorType? errorType) {
    switch (errorType) {
      case AuthErrorType.invalidCode:
        return Colors.red.shade200;
      case AuthErrorType.codeExpired:
        return Colors.orange.shade200;
      default:
        return Colors.red.shade200;
    }
  }

  Color _getErrorIconColor(AuthErrorType? errorType) {
    switch (errorType) {
      case AuthErrorType.invalidCode:
        return Colors.red.shade600;
      case AuthErrorType.codeExpired:
        return Colors.orange.shade600;
      default:
        return Colors.red.shade600;
    }
  }

  Color _getErrorTextColor(AuthErrorType? errorType) {
    switch (errorType) {
      case AuthErrorType.invalidCode:
        return Colors.red.shade800;
      case AuthErrorType.codeExpired:
        return Colors.orange.shade800;
      default:
        return Colors.red.shade800;
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }
}