import 'package:shared_preferences/shared_preferences.dart';

class NotificationSettingsService {
  static const String _prefix = 'chat_mute_';

  // Check if a chat is muted
  static Future<bool> isChatMuted(String chatId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('$_prefix$chatId') ?? false;
    } catch (e) {
      print('Error checking mute status: $e');
      return false;
    }
  }

  // Toggle mute status for a chat
  static Future<bool> toggleChatNotifications(String chatId, bool mute) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('$_prefix$chatId', mute);
      return true;
    } catch (e) {
      print('Error setting mute status: $e');
      return false;
    }
  }

  // Get all muted chat IDs
  static Future<List<String>> getAllMutedChats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      final mutedChatKeys = keys.where(
          (key) => key.startsWith(_prefix) && prefs.getBool(key) == true);

      return mutedChatKeys.map((key) => key.substring(_prefix.length)).toList();
    } catch (e) {
      print('Error getting muted chats: $e');
      return [];
    }
  }

  // Clear all notification settings
  static Future<bool> clearAllSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      for (var key in keys) {
        if (key.startsWith(_prefix)) {
          await prefs.remove(key);
        }
      }
      return true;
    } catch (e) {
      print('Error clearing notification settings: $e');
      return false;
    }
  }
}
