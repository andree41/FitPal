// lib/screen/notification.dart
import 'package:flutter/material.dart';
import 'package:sport_community_finder/repositories/notification_repository.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  // Fetch notifications from Supabase
  Future<void> _fetchNotifications() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final notifications = await NotificationRepository.getUserNotifications();

      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
    } catch (e) {
      print('Error fetching notifications: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Function to delete all notifications
  void _clearAllNotifications() {
    // Confirm with dialog before clearing
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all notifications'),
        content:
            const Text('Are you sure you want to delete all notifications?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);

              await NotificationRepository.deleteAllNotifications();

              setState(() {
                _notifications.clear();
              });

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('All notifications deleted')),
                );
              }
            },
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
  }

  // Function to delete single notification
  void _deleteNotification(String id) async {
    await NotificationRepository.deleteNotification(id);

    setState(() {
      _notifications.removeWhere((notification) => notification['id'] == id);
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification deleted'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          // Mark all read button
          TextButton(
            onPressed: () async {
              await NotificationRepository.markAllAsRead();

              setState(() {
                for (var notification in _notifications) {
                  notification['isRead'] = true;
                }
              });

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('All notifications marked as read')),
                );
              }
            },
            child: const Text('Mark all read'),
          ),
          // More options menu
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'clear_all') {
                _clearAllNotifications();
              } else if (value == 'refresh') {
                _fetchNotifications();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem<String>(
                value: 'clear_all',
                child: Text('Delete all'),
              ),
              const PopupMenuItem<String>(
                value: 'refresh',
                child: Text('Refresh'),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _fetchNotifications,
                  child: ListView.separated(
                    itemCount: _notifications.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final notification = _notifications[index];
                      return Dismissible(
                        key: Key(notification['id']),
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(
                            Icons.delete,
                            color: Colors.white,
                          ),
                        ),
                        direction: DismissDirection.endToStart,
                        onDismissed: (direction) {
                          _deleteNotification(notification['id']);
                        },
                        child: _buildNotificationTile(notification),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          const Text(
            'No notifications',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You\'re all caught up!',
            style: TextStyle(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationTile(Map<String, dynamic> notification) {
    final bool isUnread = notification['isRead'] == false;
    IconData notificationIcon;

    // Choose icon based on notification type
    switch (notification['type']) {
      case 'chat_message':
        notificationIcon = Icons.chat;
        break;
      case 'event_reminder':
        notificationIcon = Icons.event;
        break;
      case 'new_member':
        notificationIcon = Icons.person_add;
        break;
      case 'community_update':
        notificationIcon = Icons.campaign;
        break;
      default:
        notificationIcon = Icons.notifications;
    }

    return ListTile(
      leading: CircleAvatar(
        backgroundColor:
            isUnread ? Theme.of(context).colorScheme.primary : Colors.grey[300],
        child: Icon(
          notificationIcon,
          color: Colors.white,
        ),
      ),
      title: Text(
        notification['title'],
        style: TextStyle(
          fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: Text(notification['message']),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            notification['time'],
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          if (isUnread)
            Container(
              margin: const EdgeInsets.only(top: 4),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
      onTap: () async {
        // Mark as read
        if (!notification['isRead']) {
          await NotificationRepository.markAsRead(notification['id']);

          setState(() {
            notification['isRead'] = true;
          });
        }

        // Handle notification tap based on type
        if (notification['type'] == 'chat_message' &&
            notification['related_id'] != null) {
          // Navigate to chat screen
          // Navigator.of(context).pushNamed('/chat', arguments: notification['related_id']);

          // Show a simple snackbar instead of navigating for this example
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Opening chat: ${notification['related_id']}')),
          );
        } else {
          // Show a simple snackbar
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Notification: ${notification['title']}')),
          );
        }
      },
    );
  }
}
