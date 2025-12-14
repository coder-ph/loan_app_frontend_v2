import 'package:crypto/crypto.dart';
import 'dart:convert';

class SecurityUtils {
  // Data masking for sensitive information
  static String maskPhoneNumber(String phone) {
    if (phone.length < 4) return phone;
    final visibleDigits = phone.substring(phone.length - 3);
    return '***$visibleDigits'; // ✅ FIXED: Use the variable
  }

  static String maskEmail(String email) {
    final parts = email.split('@');
    if (parts.length != 2) return email;
    
    final username = parts[0];
    final domain = parts[1];
    
    if (username.length <= 2) {
      return '${username[0]}***@$domain';
    }
    
    final maskedUsername = '${username.substring(0, 2)}***';
    return '$maskedUsername@$domain';
  }

  static String maskString(String text, {int visibleStart = 2, int visibleEnd = 2}) {
    if (text.length <= visibleStart + visibleEnd) return text;
    
    final start = text.substring(0, visibleStart);
    final end = text.substring(text.length - visibleEnd);
    final maskedLength = text.length - visibleStart - visibleEnd;
    
    return '$start${'*' * maskedLength}$end';
  }

  // Input validation
  static bool isValidEmail(String email) {
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email);
  }

  static bool isValidPhone(String phone) {
    final phoneRegex = RegExp(r'^\+?[0-9]{10,15}$');
    return phoneRegex.hasMatch(phone);
  }

  static bool isValidPhoneNumber(String phone) {
    return isValidPhone(phone);
  }

  static bool isValidPassword(String password) {
    // At least 8 characters, 1 uppercase, 1 lowercase, 1 number, 1 special character
    final passwordRegex = RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]{8,}$');
    return passwordRegex.hasMatch(password);
  }

  // Amount validation
  static bool isValidAmount(double amount) {
    return amount > 0 && amount <= 1000000;
  }

  // Transaction ID validation
  static bool isValidTransactionId(String transactionId) {
    return transactionId.length >= 8 && transactionId.length <= 20;
  }

  // Session security
  static String generateSessionId() {
    final random = DateTime.now().millisecondsSinceEpoch.toString();
    final bytes = utf8.encode(random);
    return sha256.convert(bytes).toString();
  }

  // XSS prevention
  static String sanitizeInput(String input) {
    return input
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#x27;')
        .replaceAll('/', '&#x2F;');
  }

  // Rate limiting helper
  static bool isWithinRateLimit(DateTime lastAttempt, int maxAttempts, Duration timeWindow) {
    return DateTime.now().difference(lastAttempt) < timeWindow;
  }
}