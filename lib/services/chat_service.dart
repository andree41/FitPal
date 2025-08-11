import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sport_community_finder/services/notification_service.dart';
import 'package:sport_community_finder/repositories/notification_repository.dart';
import 'package:sport_community_finder/services/notification_settings_service.dart'; // Add this import

class SupabaseService {
  // Get the Supabase client instance
  static final SupabaseClient client = Supabase.instance.client;
  static final NotificationService _notificationService = NotificationService();

  // User operations
  static Future<List<Map<String, dynamic>>> getUsers() async {
    try {
      // Updated table name from profiles to users
      final response = await client
          .from('users')
          .select('id, name, avatar_url, last_seen')
          .neq('id', client.auth.currentUser!.id) // Exclude current user
          .order('name');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching users: $e');
      rethrow;
    }
  }

  // Chat operations
  static Future<List<Map<String, dynamic>>> getChats() async {
    try {
      final String userId = client.auth.currentUser!.id;

      // Fetch all chats where the current user is a participant
      final response = await client
          .from('chats')
          .select('''
            id, name, avatar_url, is_group, last_message_at, created_at,
            chat_participants!inner (user_id, role)
          ''')
          .eq('chat_participants.user_id', userId)
          .order('last_message_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching chats: $e');
      rethrow;
    }
  }

  static Future<Map<String, dynamic>?> getChatById(String chatId) async {
    try {
      final response = await client
          .from('chats')
          .select('id, name, avatar_url, is_group, created_at')
          .eq('id', chatId)
          .maybeSingle(); // Use maybeSingle instead of single to avoid errors when no chat is found

      return response; // This will be null if no chat was found
    } catch (e) {
      print('Error fetching chat by ID: $e');
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> getChatParticipants(
      String chatId) async {
    try {
      // Updated table reference from profiles to users
      final response = await client
          .from('chat_participants')
          .select('user_id, role, users:users(id, name, avatar_url, bio)')
          .eq('chat_id', chatId);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching chat participants: $e');
      rethrow;
    }
  }

  // Message operations with pagination
  static Future<List<Map<String, dynamic>>> getMessagesByChat(String chatId,
      {int limit = 20, int offset = 0}) async {
    try {
      // Updated table reference from profiles to users
      final response = await client
          .from('messages')
          .select(
              'id, content, created_at, user_id, is_image, image_url, users:users(name, avatar_url)')
          .eq('chat_id', chatId)
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      // Since there's no is_read column, we'll skip marking messages as read
      // await _markMessagesAsRead(chatId);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching messages: $e');
      rethrow;
    }
  }

  // Since we can't mark messages as read without that column, let's implement a dummy version
  static Future<void> _markMessagesAsRead(String chatId) async {
    // No implementation needed since there's no is_read column
    print('Message read status tracking not implemented in this schema.');
  }

  static Future<int> getUnreadMessageCount(String chatId) async {
    // Since there's no is_read column, we'll return 0 as a fallback
    print('Unread message counting not implemented in this schema.');
    return 0;
  }

  static Future<void> sendMessage(String chatId, String content,
      {bool isImage = false, String? imageUrl, String? communityId}) async {
    try {
      final userId = client.auth.currentUser!.id;

      print('Sending message to chat ID: $chatId'); // Debug log

      // First, try to get the chat to confirm it exists
      final chatCheck = await client
          .from('chats')
          .select('id, is_group, name')
          .eq('id', chatId)
          .maybeSingle();

      if (chatCheck == null) {
        throw Exception('Chat does not exist with ID: $chatId');
      }

      // Since we don't have community_id in the chats table, we'll just use the provided communityId
      final String? chatCommunityId = communityId;

      // Create message in database
      await client.from('messages').insert({
        'chat_id': chatId,
        'user_id': userId,
        'content': content,
        'is_image': isImage,
        'image_url': imageUrl,
      });

      // Update last_message_at in the chat
      await client
          .from('chats')
          .update({'last_message_at': DateTime.now().toIso8601String()}).eq(
              'id', chatId);

      // Handle notifications
      try {
        // Get chat participants for notifications
        final participants = await getChatParticipants(chatId);
        final bool isGroupChat = chatCheck['is_group'] ?? false;
        final String chatName = chatCheck['name'] ?? 'Chat';

        // Get sender data
        final senderData =
            await client.from('users').select('name').eq('id', userId).single();
        final String senderName = senderData['name'] ?? 'Someone';

        // Send notifications to all participants except the sender
        for (var participant in participants) {
          final participantUserId = participant['user_id'];
          if (participantUserId != userId) {
            // Check if this user has muted notifications for this chat
            // Replace database check with SharedPreferences
            final isMuted =
                await NotificationSettingsService.isChatMuted(chatId);

            // Always create in-app notification regardless of mute status
            await NotificationRepository.createChatMessageNotification(
              recipientId: participantUserId,
              senderId: userId,
              senderName: senderName,
              chatId: chatId,
              message: isImage ? 'Sent an image' : content,
              isGroupChat: isGroupChat,
              chatName: isGroupChat ? chatName : null,
            );

            // Only send push notification if not muted
            if (!isMuted) {
              final String notificationTitle =
                  isGroupChat ? '$senderName in $chatName' : senderName;
              final String notificationBody =
                  isImage ? 'Sent an image' : content;

              await _notificationService.sendPushNotification(
                userId: participantUserId,
                title: notificationTitle,
                body: notificationBody,
                data: {
                  'type': 'chat_message',
                  'chat_id': chatId,
                  'sender_id': userId,
                  'community_id': chatCommunityId,
                },
              );
            }
          }
        }
      } catch (notificationError) {
        // Log notification error but don't fail the message send
        print('Error sending notifications: $notificationError');
      }
    } catch (e) {
      print('Error sending message: $e');
      rethrow;
    }
  }

  // Simple implementation of getChatMedia to avoid errors
  static Future<List<Map<String, dynamic>>> getChatMedia(String chatId,
      {int limit = 20, int offset = 0, String? mediaType}) async {
    try {
      // Basic query without complex filters
      final response = await client
          .from('messages')
          .select('id, created_at, user_id, image_url')
          .eq('chat_id', chatId)
          .eq('is_image', true)
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      print('Fetched ${response.length} media items from chat $chatId');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching chat media: $e');
      // Return empty list instead of throwing to avoid crashes
      return [];
    }
  }

  // Updated createGroupChat implementation with communityId support
  static Future<Map<String, dynamic>> createGroupChat({
    required String name,
    String? avatarUrl,
    required List<String> memberIds,
    String? communityId,
  }) async {
    try {
      final userId = client.auth.currentUser!.id;

      // Make sure creator is included in members
      if (!memberIds.contains(userId)) {
        memberIds.add(userId);
      }

      // Validate that all users exist in the users table before proceeding
      final validUsers = await _validateUsersExist(memberIds);
      if (validUsers.length != memberIds.length) {
        // Some users don't exist in the users table
        final missingUsers =
            memberIds.where((id) => !validUsers.contains(id)).toList();
        throw Exception(
            'Some users do not exist in the users table: $missingUsers');
      }

      // Create the chat
      final chatResponse = await client
          .from('chats')
          .insert({
            'name': name,
            'avatar_url': avatarUrl,
            'is_group': true,
            'last_message_at': DateTime.now().toIso8601String(),
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      final String chatId = chatResponse['id'].toString();

      // Add participants
      for (var memberId in memberIds) {
        await client.from('chat_participants').insert({
          'chat_id': chatId,
          'user_id': memberId,
          'role': memberId == userId ? 'admin' : 'member',
          'joined_at': DateTime.now().toIso8601String(),
        });
      }

      // Send initial message to mark chat as started
      try {
        final welcomeMessage = communityId != null
            ? 'Welcome to the $name community chat!'
            : 'Group chat created';

        await sendMessage(chatId, welcomeMessage, communityId: communityId);
      } catch (msgError) {
        print('Error sending initial message: $msgError');
      }

      return chatResponse;
    } catch (e) {
      print('Error creating group chat: $e');
      throw Exception('Failed to create group chat: ${e.toString()}');
    }
  }

  // New helper method to validate users exist before adding them to chat
  static Future<List<String>> _validateUsersExist(List<String> userIds) async {
    if (userIds.isEmpty) return [];

    try {
      // First check if these users exist in the auth.users table
      final authUsers =
          await client.from('users').select('id').inFilter('id', userIds);

      // Return list of valid user IDs
      return List<String>.from(authUsers.map((user) => user['id']));
    } catch (e) {
      print('Error validating users: $e');
      return [];
    }
  }

  // Sync user from auth.users to local users table if needed
  static Future<void> syncUserToUsersTable(String userId) async {
    try {
      // Check if user exists in users table
      final existingUser = await client
          .from('users')
          .select('id')
          .eq('id', userId)
          .maybeSingle();

      if (existingUser == null) {
        // User doesn't exist in users table, try to get from auth.users via profiles
        final profileData = await client
            .from('profiles')
            .select('id, full_name, avatar_url')
            .eq('id', userId)
            .maybeSingle();

        if (profileData != null) {
          // Create entry in users table
          await client.from('users').insert({
            'id': userId,
            'name': profileData['full_name'] ?? 'New User',
            'avatar_url': profileData['avatar_url'],
            'created_at': DateTime.now().toIso8601String(),
          });
          print('User synced to users table: $userId');
        }
      }
    } catch (e) {
      print('Error syncing user to users table: $e');
    }
  }

  // New method to update group chat name
  static Future<void> updateGroupChatName(String chatId, String newName) async {
    try {
      final userId = client.auth.currentUser!.id;

      // First verify the chat exists
      final chat = await getChatById(chatId);
      if (chat == null) {
        throw Exception('Chat not found with ID: $chatId');
      }

      // Check if it's a group chat
      if (chat['is_group'] != true) {
        throw Exception('Cannot update name: This is not a group chat');
      }

      // Check if user is a participant in this chat (optional: check if admin)
      final participants = await getChatParticipants(chatId);
      final userParticipant = participants.firstWhere(
        (p) => p['user_id'] == userId,
        orElse: () => <String, dynamic>{},
      );

      if (userParticipant == null) {
        throw Exception('You are not a participant in this chat');
      }

      // Update the chat name
      await client.from('chats').update({'name': newName}).eq('id', chatId);

      // Send a system message about the name change
      await sendMessage(chatId, 'Group name changed to "$newName"');

      print('Successfully updated group chat name to: $newName');
    } catch (e) {
      print('Error updating group chat name: $e');
      rethrow;
    }
  }

  // Enhanced delete chat implementation
  static Future<void> deleteChat(String chatId) async {
    try {
      final userId = client.auth.currentUser!.id;
      print('Deleting chat with ID: $chatId');

      // First verify the chat exists
      final chat = await getChatById(chatId);
      if (chat == null) {
        throw Exception('Chat not found with ID: $chatId');
      }

      // If it's a group chat, check if user is admin before allowing full deletion
      if (chat['is_group'] == true) {
        // Get user's role in the chat
        final participants = await getChatParticipants(chatId);
        final userParticipant = participants.firstWhere(
          (p) => p['user_id'] == userId,
          orElse: () => <String, dynamic>{},
        );

        if (userParticipant == null) {
          throw Exception('You are not a participant in this chat');
        }

        final isAdmin = userParticipant['role'] == 'admin';

        if (isAdmin) {
          // Admin can delete the entire group chat
          await client.from('chats').delete().eq('id', chatId);
          print('Admin deleted group chat: $chatId');
        } else {
          // Non-admin can only leave the group
          await client
              .from('chat_participants')
              .delete()
              .eq('chat_id', chatId)
              .eq('user_id', userId);

          // Send a message that user left
          try {
            // Get user data for the message
            final userData = await client
                .from('users')
                .select('name')
                .eq('id', userId)
                .single();
            final userName = userData['name'] ?? 'A user';

            // Send the leave message
            await sendMessage(chatId, '$userName left the group');
          } catch (msgError) {
            print('Error sending left group message: $msgError');
          }

          print('User left group chat: $chatId');
        }
        return;
      }

      // For direct chats, delete the chat and all related data
      await client.from('chats').delete().eq('id', chatId);
      print('Successfully deleted chat: $chatId');
    } catch (e) {
      print('Error deleting chat: $e');
      rethrow;
    }
  }

  // Simple method to toggle notifications for a chat
  static Future<bool> toggleChatNotifications(String chatId, bool mute) async {
    return NotificationSettingsService.toggleChatNotifications(chatId, mute);
  }

  // Simple method to check if notifications are muted for a chat
  static Future<bool> isChatMuted(String chatId) async {
    return NotificationSettingsService.isChatMuted(chatId);
  }
}
