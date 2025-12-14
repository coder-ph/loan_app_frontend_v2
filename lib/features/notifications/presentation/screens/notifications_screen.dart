import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:loan_app/features/notifications/data/models/notification_models.dart';
import 'package:loan_app/core/widgets/empty_state.dart';
import 'package:loan_app/core/widgets/error_state.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;
  int _currentPage = 1;
  bool _hasMoreItems = true;

  @override
  void initState() {
    super.initState();
    // Load notifications when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationsProvider.notifier).loadNotifications();
      _resetPagination();
    });

    // Setup scroll listener for pagination
    _scrollController.addListener(_onScroll);
  }

  void _resetPagination() {
    setState(() {
      _currentPage = 1;
      _hasMoreItems = true;
      _isLoadingMore = false;
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
      _loadMoreNotifications();
    }
  }

  Future<void> _loadMoreNotifications() async {
    final state = ref.read(notificationsProvider);
    
    if (!_isLoadingMore && _hasMoreItems && state.pagination?.hasNext == true) {
      setState(() {
        _isLoadingMore = true;
      });
      
      final nextPage = _currentPage + 1;
      
      try {
        // Load next page of notifications
        await ref.read(notificationsProvider.notifier).loadNotifications(
          page: nextPage,
          unreadOnly: state.showUnreadOnly,
        );
        
        // Update pagination state
        final newState = ref.read(notificationsProvider);
        setState(() {
          _currentPage = nextPage;
          _hasMoreItems = newState.pagination?.hasNext ?? false;
          _isLoadingMore = false;
        });
      } catch (error) {
        setState(() {
          _isLoadingMore = false;
        });
        // Error is already handled in the provider
      }
    }
  }

  Future<void> _refreshNotifications() async {
    _resetPagination();
    await ref.read(notificationsProvider.notifier).refreshNotifications();
    
    // Update pagination state after refresh
    final state = ref.read(notificationsProvider);
    setState(() {
      _hasMoreItems = state.pagination?.hasNext ?? false;
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notificationsState = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          // Mark all as read
          if (notificationsState.unreadCount > 0)
            IconButton(
              icon: const Icon(Icons.done_all),
              onPressed: () => _showMarkAllReadDialog(context),
              tooltip: 'Mark all as read',
            ),
          // Filter unread
          IconButton(
            icon: Icon(
              notificationsState.showUnreadOnly 
                  ? Icons.filter_alt 
                  : Icons.filter_alt_outlined,
            ),
            onPressed: () {
              _resetPagination();
              ref.read(notificationsProvider.notifier).toggleUnreadFilter();
            },
            tooltip: notificationsState.showUnreadOnly ? 'Show all' : 'Show unread only',
          ),
        ],
      ),
      body: Column(
        children: [
          // Unread Count Banner
          if (notificationsState.unreadCount > 0 && !notificationsState.showUnreadOnly)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade300),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_active, color: AppTheme.primaryColor, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    '${notificationsState.unreadCount} unread notification${notificationsState.unreadCount == 1 ? '' : 's'}',
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 16),
                  TextButton(
                    onPressed: () {
                      _resetPagination();
                      ref.read(notificationsProvider.notifier).toggleUnreadFilter();
                    },
                    child: const Text('Show unread'),
                  ),
                ],
              ),
            ),

          // Notifications List
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshNotifications,
              child: _buildNotificationsList(notificationsState),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationsList(NotificationsState state) {
    if (state.isLoading && state.notifications.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null && state.notifications.isEmpty) {
      return ErrorState(
        title: 'Unable to load notifications',
        description: state.error!,
        buttonText: 'Try Again',
        onRetry: _refreshNotifications,
      );
    }

    if (state.filteredNotifications.isEmpty) {
      return EmptyState(
        icon: state.showUnreadOnly ? Icons.notifications_off : Icons.notifications_none,
        title: state.showUnreadOnly ? 'No unread notifications' : 'No notifications yet',
        description: state.showUnreadOnly 
            ? 'You\'re all caught up!' 
            : 'Notifications will appear here',
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: state.filteredNotifications.length + (_isLoadingMore ? 1 : 0) + (_hasMoreItems && !_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        // Loading indicator for pagination
        if (_isLoadingMore && index == state.filteredNotifications.length) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(),
            ),
          );
        }
        
        // Load more trigger item
        if (!_isLoadingMore && _hasMoreItems && index == state.filteredNotifications.length) {
          return _buildLoadMoreTrigger();
        }
        
        final notification = state.filteredNotifications[index];
        return _buildNotificationItem(context, notification);
      },
    );
  }

  Widget _buildLoadMoreTrigger() {
    return GestureDetector(
      onTap: _loadMoreNotifications,
      child: Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.expand_more, color: AppTheme.primaryColor),
            const SizedBox(width: 8),
            Text(
              'Load more notifications',
              style: TextStyle(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationItem(BuildContext context, NotificationModel notification) {
    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.green,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.done_all, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.endToStart && !notification.isRead) {
          await ref.read(notificationsProvider.notifier).markAsRead(notification.id);
          return false; // Don't dismiss, just mark as read
        }
        return false;
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        color: notification.isRead ? Colors.white : AppTheme.primaryColor.withOpacity(0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: notification.typeColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              notification.typeIcon,
              color: notification.typeColor,
              size: 20,
            ),
          ),
          title: Text(
            notification.title,
            style: TextStyle(
              fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold,
              fontSize: 16,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                notification.message,
                style: TextStyle(
                  color: Colors.grey.shade700,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    notification.typeDisplay,
                    style: TextStyle(
                      fontSize: 12,
                      color: notification.typeColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    notification.formattedDate,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ],
          ),
          trailing: notification.isRead
              ? null
              : Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryColor,
                    shape: BoxShape.circle,
                  ),
                ),
          onTap: () {
            if (!notification.isRead) {
              ref.read(notificationsProvider.notifier).markAsRead(notification.id);
            }
            _handleNotificationTap(notification);
          },
          onLongPress: () {
            _showNotificationOptions(context, notification);
          },
        ),
      ),
    );
  }

  void _handleNotificationTap(NotificationModel notification) {
    // Handle navigation based on notification type
    switch (notification.type) {
      case 'LOAN_APPLICATION_APPROVED':
      case 'LOAN_APPLICATION_REJECTED':
      case 'LOAN_APPLICATION_AMENDED':
        // Navigate to applications screen
        context.push('/my-applications');
        break;
      case 'LOAN_DISBURSED':
        // Navigate to loans screen
        context.push('/my-loans');
        break;
      case 'REPAYMENT_RECEIVED':
      case 'PAYMENT_DUE':
        // Navigate to repayment screen
        context.push('/repayments');
        break;
      default:
        // Show notification details
        _showNotificationDetails(context, notification);
    }
  }

  void _showNotificationDetails(BuildContext context, NotificationModel notification) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(notification.typeIcon, color: notification.typeColor),
            const SizedBox(width: 8),
            Text(notification.title),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(notification.message),
            const SizedBox(height: 16),
            Text(
              'Type: ${notification.typeDisplay}',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
            Text(
              'Received: ${notification.formattedDate}',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showNotificationOptions(BuildContext context, NotificationModel notification) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.info),
              title: const Text('View Details'),
              onTap: () {
                Navigator.of(context).pop();
                _showNotificationDetails(context, notification);
              },
            ),
            if (!notification.isRead)
              ListTile(
                leading: const Icon(Icons.done),
                title: const Text('Mark as Read'),
                onTap: () {
                  Navigator.of(context).pop();
                  ref.read(notificationsProvider.notifier).markAsRead(notification.id);
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Dismiss'),
              onTap: () {
                Navigator.of(context).pop();
                // TODO: Implement dismiss/delete functionality
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showMarkAllReadDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark all as read?'),
        content: const Text('This will mark all notifications as read.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              ref.read(notificationsProvider.notifier).markAllAsRead();
            },
            child: const Text('Mark All'),
          ),
        ],
      ),
    );
  }
}