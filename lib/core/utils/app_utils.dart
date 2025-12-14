import 'package:intl/intl.dart';

class AppUtils {
  // Formatting functions - KEEP THESE
  static String formatCurrency(double amount) {
    return 'KSh ${amount.toStringAsFixed(0)}';
  }

  static String formatDate(DateTime date, {String format = 'dd/MM/yyyy'}) {
    return DateFormat(format).format(date);
  }

  static String formatDateTime(DateTime dateTime) {
    return DateFormat('dd/MM/yyyy HH:mm').format(dateTime);
  }

  static String getTimeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return formatDate(date);
    }
  }

  // Loan calculation functions - KEEP THESE
  static double calculateLoanTotal(double principal, double interestRate, int term) {
    return principal + (principal * interestRate * term / 12);
  }

  static double calculateMonthlyPayment(double totalAmount, int term) {
    return totalAmount / term;
  }

  // ❌ REMOVED: All masking and validation functions (moved to SecurityUtils)
}