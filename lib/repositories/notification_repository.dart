import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

class NotificationRepository {
  static final _client = Supabase.instance.client;

  // Create a notification in the database
  static Future<Map<String, dynamic>> createNotification({
    required String userId,
    required String type,
    required String content,
    String? relatedId,
  }) async {
    try {
      final data = {
        'user_id': userId,
        'type': type,
        'content': content,
        'related_id': relatedId,
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      };

      final response =
          await _client.from('notifications').insert(data).select().single();

      return response;
    } catch (e) {
      debugPrint('Error creating notification: $e');
      rethrow;
    }
  }

  // Create a chat message notification
  static Future<Map<String, dynamic>> createChatMessageNotification({
    required String recipientId,
    required String senderId,
    required String senderName,
    required String chatId,
    required String message,
    required bool isGroupChat,
    String? chatName,
  }) async {
    try {
      // Create notification content based on if it's a group chat or direct message
      final String content = isGroupChat
          ? '$senderName in ${chatName ?? 'group chat'}: $message'
          : '$senderName: $message';

      final data = {
        'user_id': recipientId,
        'type': 'chat_message',
        'content': content,
        'related_id': chatId,
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      };

      final response =
          await _client.from('notifications').insert(data).select().single();

      debugPrint('Created chat message notification for user $recipientId');
      return response;
    } catch (e) {
      debugPrint('Error creating chat message notification: $e');
      rethrow;
    }
  }

  // Create an RSVP notification
  static Future<Map<String, dynamic>> createRsvpNotification({
    required String userId,
    required String eventId,
    required String eventName,
    required String status,
  }) async {
    try {
      final data = {
        'user_id': userId,
        'type': 'rsvp_confirmation',
        'content': 'Your RSVP for $eventName is confirmed ($status)',
        'related_id': eventId,
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      };

      final response =
          await _client.from('notifications').insert(data).select().single();

      return response;
    } catch (e) {
      debugPrint('Error creating RSVP notification: $e');
      rethrow;
    }
  }

  // Mark a notification as read
  static Future<void> markAsRead(String notificationId) async {
    try {
      await _client
          .from('notifications')
          .update({'is_read': true}).eq('id', notificationId);
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
      rethrow;
    }
  }

  // Mark all notifications as read for the current user
  static Future<void> markAllAsRead() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return;

      await _client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);

      debugPrint(
          'Successfully marked all notifications as read for user $userId');
    } catch (e) {
      debugPrint('Error marking all notifications as read: $e');
      rethrow;
    }
  }

  // Create a community notification
  static Future<Map<String, dynamic>> createCommunityNotification({
    required String userId,
    required String communityId,
    required String communityName,
    required String notificationType,
  }) async {
    try {
      String content;
      switch (notificationType) {
        case 'new_member':
          content = 'A new member joined $communityName';
          break;
        case 'event_created':
          content = 'A new event was created in $communityName';
          break;
        default:
          content = 'Community notification: $communityName';
      }

      final data = {
        'user_id': userId,
        'type': 'community_$notificationType',
        'content': content,
        'related_id': communityId,
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      };

      final response =
          await _client.from('notifications').insert(data).select().single();

      return response;
    } catch (e) {
      debugPrint('Error creating community notification: $e');
      rethrow;
    }
  }

  // Get user notifications
  static Future<List<Map<String, dynamic>>> getUserNotifications() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return [];

      final response = await _client
          .from('notifications')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(50);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting user notifications: $e');
      return [];
    }
  }

  // Get unread notification count
  static Future<int> getUnreadCount() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return 0;

      final response = await _client
          .from('notifications')
          .count()
          .eq('user_id', userId)
          .eq('is_read', false);

      return response;
    } catch (e) {
      debugPrint('Error getting unread count: $e');
      return 0;
    }
  }

  // Delete a notification
  static Future<void> deleteNotification(String notificationId) async {
    try {
      await _client.from('notifications').delete().eq('id', notificationId);
    } catch (e) {
      debugPrint('Error deleting notification: $e');
      rethrow;
    }
  }

  // Delete all notifications for the current user
  static Future<void> deleteAllNotifications() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return;

      await _client.from('notifications').delete().eq('user_id', userId);

      debugPrint('Successfully deleted all notifications for user $userId');
    } catch (e) {
      debugPrint('Error deleting all notifications: $e');
      rethrow;
    }
  }
}
