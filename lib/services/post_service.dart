import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';

class PostService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> getUserPosts() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final response = await _supabase.from('posts').select('''
            *,
            profiles:user_id (avatar_url, username, full_name),
            post_interactions(id, interaction_type, user_id)
          ''').eq('user_id', userId).order('created_at', ascending: false);

      if (response == null) {
        return [];
      }

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching user posts: $e');
      throw Exception('Failed to fetch posts: $e');
    }
  }

  // New method to fetch posts for any user by providing their userId
  Future<List<Map<String, dynamic>>> getAnyUserPosts(String userId) async {
    try {
      final response = await _supabase.from('posts').select('''
            *,
            profiles:user_id (avatar_url, username, full_name),
            post_interactions(id, interaction_type, user_id)
          ''').eq('user_id', userId).order('created_at', ascending: false);

      if (response == null) {
        return [];
      }

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching user posts: $e');
      throw Exception('Failed to fetch posts: $e');
    }
  }

  Future<int> getPostCommentsCount(String postId) async {
    try {
      final response = await _supabase
          .from('post_comments')
          .select()
          .eq('post_id', postId)
          .count();

      return response.count;
    } catch (e) {
      debugPrint('Error fetching comments count: $e');
      return 0;
    }
  }

  Future<int> getPostLikesCount(String postId) async {
    try {
      final response = await _supabase
          .from('post_interactions')
          .select()
          .eq('post_id', postId)
          .eq('interaction_type', 'like')
          .count();

      return response.count;
    } catch (e) {
      debugPrint('Error fetching likes count: $e');
      return 0;
    }
  }

  String getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()} ${(difference.inDays / 365).floor() == 1 ? 'year' : 'years'} ago';
    }
    if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()} ${(difference.inDays / 30).floor() == 1 ? 'month' : 'months'} ago';
    }
    if (difference.inDays > 0) {
      return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
    }
    if (difference.inHours > 0) {
      return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
    }
    if (difference.inMinutes > 0) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'minute' : 'minutes'} ago';
    }
    return 'just now';
  }
}
