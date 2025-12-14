import 'package:flutter/material.dart';

enum NotificationType {
  LOAN_APPLICATION_SUBMITTED,
  LOAN_APPLICATION_APPROVED,
  LOAN_APPLICATION_REJECTED,
  LOAN_APPLICATION_AMENDED,
  LOAN_DISBURSED,
  REPAYMENT_REMINDER,
  REPAYMENT_RECEIVED,
  LOAN_OVERDUE,
  GENERAL
}

class NotificationModel {
  final String id;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final String userId;
  final DateTime createdAt;
  final DateTime updatedAt;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'],
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      type: json['type'] ?? '',
      isRead: json['isRead'] ?? false,
      userId: json['userId'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }

  String get formattedDate {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
    }
  }

  IconData get typeIcon {
    switch (type) {
      case 'LOAN_APPLICATION_APPROVED':
        return Icons.check_circle;
      case 'LOAN_APPLICATION_REJECTED':
        return Icons.cancel;
      case 'LOAN_APPLICATION_AMENDED':
        return Icons.edit_note;
      case 'LOAN_APPLICATION_SUBMITTED':
        return Icons.send;
      case 'REPAYMENT_RECEIVED':
        return Icons.payments;
      case 'REPAYMENT_REMINDER':
        return Icons.notification_important;
      case 'LOAN_DISBURSED':
        return Icons.credit_card;
      case 'LOAN_OVERDUE':
        return Icons.warning;
      case 'GENERAL':
        return Icons.info;
      default:
        return Icons.notifications;
    }
  }

  Color get typeColor {
    switch (type) {
      case 'LOAN_APPLICATION_APPROVED':
        return Colors.green;
      case 'LOAN_APPLICATION_REJECTED':
        return Colors.red;
      case 'LOAN_APPLICATION_AMENDED':
        return Colors.orange;
      case 'LOAN_APPLICATION_SUBMITTED':
        return Colors.blue;
      case 'REPAYMENT_RECEIVED':
        return Colors.green;
      case 'REPAYMENT_REMINDER':
        return Colors.orange;
      case 'LOAN_DISBURSED':
        return Colors.purple;
      case 'LOAN_OVERDUE':
        return Colors.red;
      case 'GENERAL':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  String get typeDisplay {
    switch (type) {
      case 'LOAN_APPLICATION_APPROVED':
        return 'Application Approved';
      case 'LOAN_APPLICATION_REJECTED':
        return 'Application Rejected';
      case 'LOAN_APPLICATION_AMENDED':
        return 'Application Updated';
      case 'LOAN_APPLICATION_SUBMITTED':
        return 'Application Submitted';
      case 'REPAYMENT_RECEIVED':
        return 'Payment Received';
      case 'REPAYMENT_REMINDER':
        return 'Payment Reminder';
      case 'LOAN_DISBURSED':
        return 'Loan Disbursed';
      case 'LOAN_OVERDUE':
        return 'Payment Overdue';
      case 'GENERAL':
        return 'General Notification';
      default:
        return 'Notification';
    }
  }

  bool get isUrgent {
    return type == 'LOAN_OVERDUE' || 
           type == 'REPAYMENT_REMINDER' || 
           type == 'LOAN_APPLICATION_REJECTED';
  }

  bool get isPositive {
    return type == 'LOAN_APPLICATION_APPROVED' || 
           type == 'LOAN_DISBURSED' || 
           type == 'REPAYMENT_RECEIVED';
  }
}

class NotificationListResponse {
  final List<NotificationModel> notifications;
  final PaginationInfo pagination;
  final int unreadCount;

  NotificationListResponse({
    required this.notifications,
    required this.pagination,
    required this.unreadCount,
  });

  factory NotificationListResponse.fromJson(Map<String, dynamic> json) {
    final notifications = (json['notifications'] as List)
        .map((notification) => NotificationModel.fromJson(notification))
        .toList();
    
    final pagination = PaginationInfo.fromJson(json['pagination']);
    
    return NotificationListResponse(
      notifications: notifications,
      pagination: pagination,
      unreadCount: json['unreadCount'] ?? 0,
    );
  }
}

class PaginationInfo {
  final int currentPage;
  final int totalPages;
  final int totalNotifications;
  final bool hasNext;
  final bool hasPrev;

  PaginationInfo({
    required this.currentPage,
    required this.totalPages,
    required this.totalNotifications,
    required this.hasNext,
    required this.hasPrev,
  });

  factory PaginationInfo.fromJson(Map<String, dynamic> json) {
    return PaginationInfo(
      currentPage: json['currentPage'] ?? 1,
      totalPages: json['totalPages'] ?? 1,
      totalNotifications: json['totalNotifications'] ?? 0,
      hasNext: json['hasNext'] ?? false,
      hasPrev: json['hasPrev'] ?? false,
    );
  }
}