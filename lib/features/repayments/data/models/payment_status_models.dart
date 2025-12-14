import 'package:flutter/material.dart'; 

class PaymentStatus {
  final String transactionId;
  final String status;
  final String? mpesaCode;
  final String? description;
  final DateTime? completedAt;

  PaymentStatus({
    required this.transactionId,
    required this.status,
    this.mpesaCode,
    this.description,
    this.completedAt,
  });

  factory PaymentStatus.fromJson(Map<String, dynamic> json) {
    return PaymentStatus(
      transactionId: json['transactionId'],
      status: json['status'] ?? 'PENDING',
      mpesaCode: json['mpesaCode'],
      description: json['description'],
      completedAt: json['completedAt'] != null 
          ? DateTime.parse(json['completedAt'])
          : null,
    );
  }

  bool get isCompleted => status == 'COMPLETED';
  bool get isFailed => status == 'FAILED';
  bool get isPending => status == 'PENDING';
  bool get isCancelled => status == 'CANCELLED';

  String get statusDisplay {
    switch (status) {
      case 'PENDING':
        return 'Pending';
      case 'COMPLETED':
        return 'Completed';
      case 'FAILED':
        return 'Failed';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status;
    }
  }

  Color get statusColor {
    switch (status) {
      case 'PENDING':
        return Colors.orange;
      case 'COMPLETED':
        return Colors.green;
      case 'FAILED':
        return Colors.red;
      case 'CANCELLED':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  IconData get statusIcon {
    switch (status) {
      case 'PENDING':
        return Icons.pending;
      case 'COMPLETED':
        return Icons.check_circle;
      case 'FAILED':
        return Icons.error;
      case 'CANCELLED':
        return Icons.cancel;
      default:
        return Icons.help;
    }
  }
}