import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

class SupabaseService {
  static final SupabaseClient supabase = Supabase.instance.client;

  // Get current user ID
  static String? get currentUserId => supabase.auth.currentUser?.id;

  // Get user profile by ID
  static Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    final response = await supabase
        .from('profiles')
        .select('*, community_members(community_id, role)')
        .eq('id', userId)
        .single();
    return response;
  }

  // Get user reviews
  static Future<List<Map<String, dynamic>>> getUserReviews(
      String userId) async {
    final response = await supabase
        .from('reviews') // You'll need to create this table
        .select(
            '*, reviewer:profiles(id, username, full_name, avatar_url), events(name)')
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  // Get user communities
  static Future<List<Map<String, dynamic>>> getUserCommunities(
      String userId) async {
    final response = await supabase
        .from('community_members')
        .select('*, communities(*)')
        .eq('user_id', userId);
    return List<Map<String, dynamic>>.from(response);
  }

  // Get user posts
  static Future<List<Map<String, dynamic>>> getUserPosts(String userId) async {
    final response = await supabase
        .from('posts')
        .select('*')
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  // Get post interactions
  static Future<List<Map<String, dynamic>>> getPostInteractions(
      String postId) async {
    final response = await supabase
        .from('post_interactions')
        .select('*')
        .eq('post_id', postId);
    return List<Map<String, dynamic>>.from(response);
  }

  // Get post comments count
  static Future<int> getPostCommentsCount(String postId) async {
    final response =
        await supabase.from('post_comments').select('id').eq('post_id', postId);
    return response.length; // Fix: use length instead of count
  }

  // Follow/unfollow user
  static Future<void> toggleFollowUser(
      String targetUserId, bool isFollowing) async {
    final userId = currentUserId;
    if (userId == null) return;

    if (!isFollowing) {
      // Follow user
      await supabase
          .from('user_followers')
          .insert({'follower_id': userId, 'following_id': targetUserId});
    } else {
      // Unfollow user
      await supabase
          .from('user_followers')
          .delete()
          .eq('follower_id', userId)
          .eq('following_id', targetUserId);
    }
  }

  // Check if following user
  static Future<bool> isFollowingUser(String targetUserId) async {
    final userId = currentUserId;
    if (userId == null) return false;

    final response = await supabase
        .from('user_followers')
        .select()
        .eq('follower_id', userId)
        .eq('following_id', targetUserId);
    return response.isNotEmpty;
  }

  // Review CRUD operations

  // Create a new review
  static Future<Map<String, dynamic>?> createReview({
    required String targetId,
    required String eventId,
    required int rating,
    required String reviewText,
    bool isAnonymous = false,
    String? eventName,
  }) async {
    try {
      final userId = currentUserId;
      if (userId == null) return null;

      final data = {
        'reviewer_id': userId,
        'target_id': targetId,
        'event_id': eventId,
        'rating': rating,
        'review_text': reviewText,
        'anonymous': isAnonymous,
        'reviewer_name':
            isAnonymous ? 'Anonymous' : null as Object?, // Fix: cast to Object?
        'event_name': eventName as Object?, // Fix: cast to Object?
      };

      final response =
          await supabase.from('reviews').insert(data).select().single();
      return response;
    } catch (e) {
      debugPrint('Error creating review: $e');
      return null;
    }
  }

  // Get a review by ID
  static Future<Map<String, dynamic>?> getReview(String reviewId) async {
    try {
      final response = await supabase
          .from('reviews')
          .select()
          .eq('id', reviewId)
          .maybeSingle();
      return response;
    } catch (e) {
      debugPrint('Error fetching review: $e');
      return null;
    }
  }

  // Update an existing review
  static Future<bool> updateReview({
    required String reviewId,
    required int rating,
    required String reviewText,
    required bool isAnonymous,
  }) async {
    try {
      await supabase.from('reviews').update({
        'rating': rating,
        'review_text': reviewText,
        'anonymous': isAnonymous,
        'reviewer_name':
            isAnonymous ? 'Anonymous' : null as Object?, // Fix: cast to Object?
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', reviewId);
      return true;
    } catch (e) {
      debugPrint('Error updating review: $e');
      return false;
    }
  }

  // Delete a review
  static Future<bool> deleteReview(String reviewId) async {
    try {
      await supabase.from('reviews').delete().eq('id', reviewId);
      return true;
    } catch (e) {
      debugPrint('Error deleting review: $e');
      return false;
    }
  }

  // Find existing review
  static Future<Map<String, dynamic>?> findExistingReview({
    required String targetId,
    required String eventId,
  }) async {
    try {
      final userId = currentUserId;
      if (userId == null) return null;

      final response = await supabase
          .from('reviews')
          .select()
          .eq('reviewer_id', userId)
          .eq('target_id', targetId)
          .eq('event_id', eventId)
          .maybeSingle();

      return response;
    } catch (e) {
      debugPrint('Error finding existing review: $e');
      return null;
    }
  }

  // Get all reviews for an event
  static Future<List<Map<String, dynamic>>> getEventReviews(
      String eventId) async {
    try {
      final response = await supabase.from('reviews').select('''
        id,
        reviewer_id,
        target_id,
        rating,
        review_text,
        created_at,
        updated_at,
        reviewer_name,
        reviewer_image,
        anonymous,
        profiles:reviewer_id(full_name, username, avatar_url)
      ''').eq('event_id', eventId);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching event reviews: $e');
      return [];
    }
  }
}
