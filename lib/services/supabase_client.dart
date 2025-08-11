import 'package:sport_community_finder/services/post_service.dart';
import 'package:sport_community_finder/services/reviews_service.dart';
import 'package:sport_community_finder/services/sports_interests_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

class SupabaseClient {
  static final client = Supabase.instance.client;
  static final _reviewsService = ReviewsService();
  static final _sportsInterestsService = SportsInterestsService();

  static String? get currentUserId => client.auth.currentUser?.id;

  // Get current authenticated user
  static User? get currentUser => client.auth.currentUser;

  // Initialize Supabase
  static Future<void> initialize() async {
    try {
      await Supabase.initialize(
        url: const String.fromEnvironment('SUPABASE_URL'),
        anonKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
      );
    } catch (e) {
      debugPrint('Supabase initialization error: $e');
      rethrow;
    }
  }

  // User profile methods
  static Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final response =
          await client.from('profiles').select().eq('id', userId).single();
      return response;
    } catch (e) {
      debugPrint('Error fetching user profile: $e');
      return null;
    }
  }

  // Get users the current user is following
  static Future<List<String>> getFollowing() async {
    try {
      final userId = currentUserId;
      if (userId == null) return [];

      final response = await client
          .from('user_followers')
          .select('following_id')
          .eq('follower_id', userId);

      return (response as List)
          .map((item) => item['following_id'] as String)
          .toList();
    } catch (e) {
      debugPrint('Error fetching following: $e');
      return [];
    }
  }

  // Check if current user is following another user
  static Future<bool> isFollowing(String targetUserId) async {
    try {
      final userId = currentUserId;
      if (userId == null) return false;

      debugPrint('🔍 Checking if user $userId is following $targetUserId');

      // Make sure we're checking against the follower_id and following_id fields from the user_followers table
      final response = await client
          .from('user_followers')
          .select()
          .eq('follower_id', userId)
          .eq('following_id', targetUserId)
          .limit(1);

      final isFollowing = (response as List).isNotEmpty;
      debugPrint('📊 Following status: $isFollowing');

      return isFollowing;
    } catch (e) {
      debugPrint('❌ Error checking following status: $e');
      return false;
    }
  }

  // Follow or unfollow a user - Revised with better debugging and table structure
  static Future<void> toggleFollowUser(
      String targetUserId, bool currentlyFollowing) async {
    try {
      final userId = currentUserId;
      if (userId == null) throw Exception('No authenticated user');

      // Prevent self-following
      if (userId == targetUserId) {
        throw Exception('Cannot follow yourself');
      }

      debugPrint(
          '🔄 Toggling follow status: currentlyFollowing=$currentlyFollowing');
      debugPrint('🔄 Current user: $userId, Target user: $targetUserId');

      if (currentlyFollowing) {
        // UNFOLLOW: First verify record exists
        final checkRecord = await client
            .from('user_followers')
            .select()
            .eq('follower_id', userId)
            .eq('following_id', targetUserId);

        debugPrint('🔍 Found ${checkRecord.length} records to delete');

        if (checkRecord.isNotEmpty) {
          // Only attempt to delete if record exists
          final response = await client
              .from('user_followers')
              .delete()
              .eq('follower_id', userId)
              .eq('following_id', targetUserId);

          debugPrint('✅ Unfollow successful: ${response != null}');
        } else {
          debugPrint('⚠️ No follow record found to delete');
        }
      } else {
        // FOLLOW: Clear explicit request with proper data types
        try {
          debugPrint('🔄 Inserting new follow relationship');

          await client.from('user_followers').insert({
            'follower_id': userId,
            'following_id': targetUserId,
            // Include created_at explicitly to ensure it's not null
            'created_at': DateTime.now().toIso8601String(),
          });

          debugPrint('✅ Follow successful');
        } catch (insertError) {
          // Check if error is due to unique constraint (already following)
          debugPrint('⚠️ Insert error details: $insertError');
          if (insertError.toString().contains('unique constraint')) {
            debugPrint('⚠️ User is already following this target');
          } else {
            rethrow;
          }
        }
      }

      // Verify the current state after operation
      final verifyStatus = await isFollowing(targetUserId);
      debugPrint('🔍 After toggle, following status is now: $verifyStatus');

      // Check if the operation was successful by comparing with expected state
      if (verifyStatus == currentlyFollowing) {
        throw Exception('Follow status did not change as expected');
      }
    } catch (e) {
      debugPrint('❌ Error toggling follow: $e');
      rethrow;
    }
  }

  // Helper method to send notification when someone follows a user
  static Future<void> _sendFollowNotification(String targetUserId) async {
    try {
      final follower = currentUser;
      if (follower == null) return;

      // Get follower's profile info for the notification
      final followerProfile = await getUserProfile(follower.id);
      if (followerProfile == null) return;

      final followerName = followerProfile['full_name'] ??
          followerProfile['username'] ??
          'Someone';

      // Create a notification for the target user
      await client.from('notifications').insert({
        'user_id': targetUserId,
        'type': 'follow',
        'content': '$followerName started following you',
        'related_id': follower.id,
      });

      debugPrint('✅ Follow notification sent to user $targetUserId');
    } catch (e) {
      debugPrint('⚠️ Error sending follow notification: $e');
      // Don't rethrow - this is optional functionality
    }
  }

  // Get users that the current user is following
  static Future<List<Map<String, dynamic>>> getFollowingUsers() async {
    try {
      final userId = currentUserId;
      if (userId == null) return [];

      final response = await client.from('user_followers').select('''
            following_id,
            following:following_id(
              id, 
              name, 
              avatar_url, 
              bio
            )
          ''').eq('follower_id', userId);

      if (response is List) {
        return response.map((item) => item as Map<String, dynamic>).toList();
      }

      return [];
    } catch (e) {
      debugPrint('❌ Error fetching following users: $e');
      return [];
    }
  }

  // Get users who are following the current user (followers)
  static Future<List<Map<String, dynamic>>> getFollowers() async {
    try {
      final userId = currentUserId;
      if (userId == null) return [];

      final response = await client.from('user_followers').select('''
            follower_id,
            follower:follower_id(
              id, 
              name, 
              avatar_url, 
              bio
            )
          ''').eq('following_id', userId);

      if (response is List) {
        return response.map((item) => item as Map<String, dynamic>).toList();
      }

      return [];
    } catch (e) {
      debugPrint('❌ Error fetching followers: $e');
      return [];
    }
  }

  // Get follower count
  static Future<int> getFollowersCount(String userId) async {
    try {
      final response = await client
          .from('user_followers')
          .select()
          .eq('following_id', userId)
          .count();

      return response.count;
    } catch (e) {
      debugPrint('❌ Error getting followers count: $e');
      return 0;
    }
  }

  // Get following count
  static Future<int> getFollowingCount(String userId) async {
    try {
      final response = await client
          .from('user_followers')
          .select()
          .eq('follower_id', userId)
          .count();

      return response.count;
    } catch (e) {
      debugPrint('❌ Error getting following count: $e');
      return 0;
    }
  }

  // User reviews - Updated to use ReviewsService
  static Future<List<Map<String, dynamic>>> getUserReviews(
      String userId) async {
    try {
      return await _reviewsService.getReviewsForUser(userId);
    } catch (e) {
      debugPrint('Error fetching user reviews: $e');
      return [];
    }
  }

  // Get user rating statistics
  static Future<Map<String, dynamic>> getUserRatingStats(String userId) async {
    try {
      return await _reviewsService.getUserRatingStats(userId);
    } catch (e) {
      debugPrint('Error fetching user rating stats: $e');
      return {
        'average': 0.0,
        'count': 0,
        'distribution': {5: 0, 4: 0, 3: 0, 2: 0, 1: 0}
      };
    }
  }

  // User communities
  static Future<List<Map<String, dynamic>>> getUserCommunities(
      String userId) async {
    try {
      final response = await client
          .from('community_members')
          .select('*, communities(*)')
          .eq('user_id', userId);

      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      debugPrint('Error fetching user communities: $e');
      return [];
    }
  }

  // User posts with media
  static Future<List<Map<String, dynamic>>> getUserPosts(String userId) async {
    try {
      debugPrint('🔍 Fetching posts for user ID: $userId');
      final postService = PostService();

      // Use the proper method to get another user's posts
      final posts = await postService.getAnyUserPosts(userId);

      debugPrint('📊 Found ${posts.length} posts for user $userId');

      // Process posts to add formatted timestamps
      for (var post in posts) {
        if (post['created_at'] != null) {
          final createdAt = DateTime.parse(post['created_at']);
          post['time_ago'] = postService.getTimeAgo(createdAt);
        }
      }

      return posts;
    } catch (e) {
      debugPrint('❌ Error fetching user posts: $e');
      return [];
    }
  }

  // Get post interactions (likes)
  static Future<int> getPostLikes(String postId) async {
    try {
      final response = await client
          .from('post_interactions')
          .select('id')
          .eq('post_id', postId)
          .eq('interaction_type', 'like');

      return (response as List).length;
    } catch (e) {
      debugPrint('Error fetching post likes: $e');
      return 0;
    }
  }

  // Get post comments
  static Future<int> getPostComments(String postId) async {
    try {
      final response =
          await client.from('post_comments').select('id').eq('post_id', postId);

      return (response as List).length;
    } catch (e) {
      debugPrint('Error fetching post comments: $e');
      return 0;
    }
  }

  // Get sports interests for a specific user
  static Future<List<Map<String, dynamic>>> getUserSportsInterests(
      String userId) async {
    try {
      debugPrint('🎾 Fetching sports interests for user: $userId');

      final response = await client
          .from('sports_interests')
          .select()
          .eq('user_id', userId)
          .order('created_at');

      if (response is List) {
        debugPrint('🎾 Found ${response.length} sports interests');
        return response.map((item) => item as Map<String, dynamic>).toList();
      }

      return [];
    } catch (e) {
      debugPrint('❌ Error fetching sports interests: $e');
      return [];
    }
  }

  // Get current user's sports interests using the service
  static Future<List<Map<String, dynamic>>>
      getCurrentUserSportsInterests() async {
    try {
      return await _sportsInterestsService.getUserSportsInterests();
    } catch (e) {
      debugPrint('❌ Error fetching current user sports interests: $e');
      return [];
    }
  }

  // Update a sport interest
  static Future<bool> updateSportInterest(
      String id, Map<String, dynamic> data) async {
    try {
      await _sportsInterestsService.updateSportInterest(id, data);
      return true;
    } catch (e) {
      debugPrint('❌ Error updating sport interest: $e');
      return false;
    }
  }

  // Add a new sport interest
  static Future<bool> addSportInterest(Map<String, dynamic> data) async {
    try {
      await _sportsInterestsService.addSportInterest(data);
      return true;
    } catch (e) {
      debugPrint('❌ Error adding sport interest: $e');
      return false;
    }
  }
}
