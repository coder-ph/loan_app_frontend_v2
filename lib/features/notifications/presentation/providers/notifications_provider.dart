import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/features/notifications/data/models/notification_models.dart';
import 'package:loan_app/shared/services/api_service.dart';

class NotificationsState {
  final List<NotificationModel> notifications;
  final PaginationInfo? pagination;
  final bool isLoading;
  final String? error;
  final int unreadCount;
  final bool showUnreadOnly;
  final bool hasUnreadUrgent;
  final bool isRefreshingUnreadCount;

  NotificationsState({
    this.notifications = const [],
    this.pagination,
    this.isLoading = false,
    this.error,
    this.unreadCount = 0,
    this.showUnreadOnly = false,
    this.hasUnreadUrgent = false,
    this.isRefreshingUnreadCount = false,
  });

  NotificationsState copyWith({
    List<NotificationModel>? notifications,
    PaginationInfo? pagination,
    bool? isLoading,
    String? error,
    int? unreadCount,
    bool? showUnreadOnly,
    bool? hasUnreadUrgent,
    bool? isRefreshingUnreadCount,
  }) {
    return NotificationsState(
      notifications: notifications ?? this.notifications,
      pagination: pagination ?? this.pagination,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      unreadCount: unreadCount ?? this.unreadCount,
      showUnreadOnly: showUnreadOnly ?? this.showUnreadOnly,
      hasUnreadUrgent: hasUnreadUrgent ?? this.hasUnreadUrgent,
      isRefreshingUnreadCount: isRefreshingUnreadCount ?? this.isRefreshingUnreadCount,
    );
  }

  List<NotificationModel> get filteredNotifications {
    if (showUnreadOnly) {
      return notifications.where((notification) => !notification.isRead).toList();
    }
    return notifications;
  }

  List<NotificationModel> get urgentNotifications {
    return notifications.where((notification) => notification.isUrgent && !notification.isRead).toList();
  }

  List<NotificationModel> get latestNotifications {
    return notifications.take(5).toList();
  }

  List<NotificationModel> get positiveNotifications {
    return notifications.where((notification) => notification.isPositive).toList();
  }
}

class NotificationsNotifier extends Notifier<NotificationsState> {
  DateTime? _lastNotificationsFetch;
  DateTime? _lastUnreadCountFetch;
  static const Duration _notificationsCooldown = Duration(seconds: 30);
  static const Duration _unreadCountCooldown = Duration(seconds: 15);

  @override
  NotificationsState build() {
    // Load notifications and unread count when provider is initialized
    _loadInitialData();
    return NotificationsState();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      loadNotifications(),
      refreshUnreadCount(),
    ]);
  }

  Future<void> loadNotifications({int page = 1, bool unreadOnly = false, bool forceRefresh = false}) async {
    final now = DateTime.now();
    final canSkipFetch = !forceRefresh && 
                        _lastNotificationsFetch != null && 
                        now.difference(_lastNotificationsFetch!) < _notificationsCooldown;
    
    if (canSkipFetch && state.notifications.isNotEmpty) {
      print('⏸️ Skipping notifications fetch (cooldown active)');
      return;
    }

    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final Map<String, dynamic> params = {
        'page': page.toString(),
        'limit': '20',
      };
      
      if (unreadOnly) {
        params['unreadOnly'] = 'true';
      }
      
      final response = await ApiService.get('/notifications', queryParameters: params);
      
      if (response.data['success'] == true) {
        final notificationResponse = NotificationListResponse.fromJson(response.data['data']);
        
        // Check for urgent unread notifications
        final hasUnreadUrgent = notificationResponse.notifications
            .any((notification) => notification.isUrgent && !notification.isRead);
        
        state = state.copyWith(
          notifications: notificationResponse.notifications,
          pagination: notificationResponse.pagination,
          unreadCount: notificationResponse.unreadCount,
          isLoading: false,
          showUnreadOnly: unreadOnly,
          hasUnreadUrgent: hasUnreadUrgent,
        );
        
        _lastNotificationsFetch = now;
        print('✅ Notifications fetched successfully');
      } else {
        state = state.copyWith(
          error: 'Failed to load notifications',
          isLoading: false,
        );
      }
    } catch (error) {
      state = state.copyWith(
        error: 'Error loading notifications: $error',
        isLoading: false,
      );
    }
  }

  Future<void> refreshUnreadCount({bool forceRefresh = false}) async {
    final now = DateTime.now();
    final canSkipFetch = !forceRefresh && 
                        _lastUnreadCountFetch != null && 
                        now.difference(_lastUnreadCountFetch!) < _unreadCountCooldown;
    
    if (canSkipFetch) {
      print('⏸️ Skipping unread count refresh (cooldown active)');
      return;
    }

    if (state.isRefreshingUnreadCount) return;
    
    state = state.copyWith(isRefreshingUnreadCount: true);
    
    try {
      final response = await ApiService.getUnreadNotificationCount();
      
      if (response.data['success'] == true) {
        final newUnreadCount = response.data['data']['unreadCount'] ?? 0;
        
        // Only update state if count actually changed
        if (newUnreadCount != state.unreadCount) {
          state = state.copyWith(
            unreadCount: newUnreadCount,
            isRefreshingUnreadCount: false,
          );
          
          _lastUnreadCountFetch = now;
          print('🔄 Unread count updated: $newUnreadCount');
        } else {
          state = state.copyWith(isRefreshingUnreadCount: false);
        }
      } else {
        state = state.copyWith(isRefreshingUnreadCount: false);
      }
    } catch (error) {
      print('❌ Error refreshing unread count: $error');
      state = state.copyWith(isRefreshingUnreadCount: false);
    }
  }

  Future<void> refreshNotifications({bool forceRefresh = false}) async {
    await Future.wait([
      loadNotifications(unreadOnly: state.showUnreadOnly, forceRefresh: forceRefresh),
      refreshUnreadCount(forceRefresh: forceRefresh),
    ]);
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      final response = await ApiService.patch('/notifications/$notificationId/read');
      
      if (response.data['success'] == true) {
        // Update the notification in the list
        final updatedNotifications = state.notifications.map((notification) {
          if (notification.id == notificationId) {
            return NotificationModel(
              id: notification.id,
              title: notification.title,
              message: notification.message,
              type: notification.type,
              isRead: true,
              userId: notification.userId,
              createdAt: notification.createdAt,
              updatedAt: notification.updatedAt,
            );
          }
          return notification;
        }).toList();
        
        // Update unread count and check urgent status
        final newUnreadCount = state.unreadCount - 1;
        final hasUnreadUrgent = updatedNotifications
            .any((notification) => notification.isUrgent && !notification.isRead);
        
        state = state.copyWith(
          notifications: updatedNotifications,
          unreadCount: newUnreadCount >= 0 ? newUnreadCount : 0,
          hasUnreadUrgent: hasUnreadUrgent,
        );
        
        // Update last fetch time to prevent immediate refetch
        _lastUnreadCountFetch = DateTime.now();
      }
    } catch (error) {
      print('Error marking notification as read: $error');
    }
  }

  Future<void> markAllAsRead() async {
    try {
      final response = await ApiService.patch('/notifications/read-all');
      
      if (response.data['success'] == true) {
        // Mark all notifications as read
        final updatedNotifications = state.notifications.map((notification) {
          return NotificationModel(
            id: notification.id,
            title: notification.title,
            message: notification.message,
            type: notification.type,
            isRead: true,
            userId: notification.userId,
            createdAt: notification.createdAt,
            updatedAt: notification.updatedAt,
          );
        }).toList();
        
        state = state.copyWith(
          notifications: updatedNotifications,
          unreadCount: 0,
          hasUnreadUrgent: false,
        );
        
        // Update last fetch time to prevent immediate refetch
        _lastUnreadCountFetch = DateTime.now();
      }
    } catch (error) {
      print('Error marking all notifications as read: $error');
    }
  }

  Future<void> toggleUnreadFilter({bool forceRefresh = false}) async {
    final newFilterState = !state.showUnreadOnly;
    await loadNotifications(unreadOnly: newFilterState, forceRefresh: forceRefresh);
  }

  void clearNotifications() {
    state = state.copyWith(
      notifications: [],
      pagination: null,
      unreadCount: 0,
      hasUnreadUrgent: false,
    );
  }

  // Method to check if there are any urgent notifications
  bool hasUrgentNotifications() {
    return state.hasUnreadUrgent;
  }

  // Method to get notifications by type
  List<NotificationModel> getNotificationsByType(String type) {
    return state.notifications.where((notification) => notification.type == type).toList();
  }

  List<NotificationModel> get latestNotifications {
    return state.notifications.take(5).toList();
  }

  // Quick method to check if there are unread notifications
  bool get hasUnreadNotifications {
    return state.unreadCount > 0;
  }

  // Get unread count for display
  int get displayUnreadCount {
    return state.unreadCount > 99 ? 99 : state.unreadCount;
  }

  // Helper method to check if we can fetch notifications
  bool get canFetchNotifications {
    final now = DateTime.now();
    return _lastNotificationsFetch == null || 
           now.difference(_lastNotificationsFetch!) >= _notificationsCooldown;
  }

  // Helper method to check if we can fetch unread count
  bool get canFetchUnreadCount {
    final now = DateTime.now();
    return _lastUnreadCountFetch == null || 
           now.difference(_lastUnreadCountFetch!) >= _unreadCountCooldown;
  }
}

final notificationsProvider = NotifierProvider<NotificationsNotifier, NotificationsState>(() {
  return NotificationsNotifier();
});

// Provider for just the unread count (for performance)
final unreadCountProvider = Provider<int>((ref) {
  return ref.watch(notificationsProvider.select((state) => state.unreadCount));
});

final hasUnreadNotificationsProvider = Provider<bool>((ref) {
  return ref.watch(unreadCountProvider) > 0;
});

// NEW: Add a provider to force refresh notifications
final forceRefreshNotificationsProvider = FutureProvider<void>((ref) async {
  final notifier = ref.read(notificationsProvider.notifier);
  return notifier.refreshNotifications(forceRefresh: true);
});