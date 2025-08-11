import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';

class ReviewsService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Get reviews where the user is the reviewer
  Future<List<Map<String, dynamic>>> getUserReviews() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final response = await _supabase.from('reviews').select('''
            id, 
            rating, 
            review_text, 
            created_at, 
            updated_at,
            reviewer_name, 
            reviewer_image,
            event_name,
            event_id,
            target_id,
            anonymous,
            events(name, image)
          ''').eq('reviewer_id', userId).order('created_at', ascending: false);

      if (response is List) {
        return response.map((item) => item as Map<String, dynamic>).toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching user reviews: $e');
      return [];
    }
  }

  /// Get reviews received for events created by the user
  Future<List<Map<String, dynamic>>> getReceivedReviews() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Query for reviews on events where the user is the creator
      final response = await _supabase
          .from('reviews')
          .select('''
            id, 
            rating, 
            review_text, 
            created_at, 
            reviewer_name, 
            reviewer_image,
            event_name,
            event_id,
            events!inner(created_by, name, image)
          ''')
          .eq('events.created_by', userId)
          .order('created_at', ascending: false);

      if (response is List) {
        return response.map((item) => item as Map<String, dynamic>).toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching received reviews: $e');
      return [];
    }
  }

  /// Get reviews for a specific user (profile)
  Future<List<Map<String, dynamic>>> getReviewsForUser(String userId) async {
    try {
      debugPrint('🔍 Fetching reviews for user ID: $userId');

      // Query for reviews where this user is the reviewer
      final response = await _supabase.from('reviews').select('''
            id, 
            reviewer_id,
            rating, 
            review_text, 
            created_at, 
            reviewer_name, 
            reviewer_image,
            event_name,
            event_id,
            events(name, image)
          ''').eq('reviewer_id', userId).order('created_at', ascending: false);

      debugPrint('📊 Found ${response.length} reviews by user $userId');

      if (response is List) {
        return response.map((item) => item as Map<String, dynamic>).toList();
      }
      return [];
    } catch (e) {
      debugPrint('❌ Error fetching user reviews: $e');
      return [];
    }
  }

  /// Calculate user's average rating and rating counts from reviews
  Future<Map<String, dynamic>> getUserRatingStats(String userId) async {
    try {
      final reviews = await getReviewsForUser(userId);

      // Default result with zero values
      final Map<String, dynamic> result = {
        'average': 0.0,
        'count': 0,
        'distribution': <int, int>{5: 0, 4: 0, 3: 0, 2: 0, 1: 0}
      };

      if (reviews.isEmpty) return result;

      // Calculate distribution
      for (final review in reviews) {
        final rating = review['rating'] as int? ?? 3;
        // Fix: Handle nullable access with null-aware operators
        final Map<int, int> distribution =
            result['distribution'] as Map<int, int>;
        distribution[rating] = (distribution[rating] ?? 0) + 1;
      }

      // Calculate average
      int sum = 0;
      for (final review in reviews) {
        sum += review['rating'] as int? ?? 0;
      }

      result['count'] = reviews.length;
      result['average'] = reviews.isNotEmpty ? sum / reviews.length : 0.0;

      return result;
    } catch (e) {
      debugPrint('❌ Error calculating user rating stats: $e');
      return {
        'average': 0.0,
        'count': 0,
        'distribution': <int, int>{5: 0, 4: 0, 3: 0, 2: 0, 1: 0}
      };
    }
  }

  /// Create a new review
  Future<Map<String, dynamic>?> createReview({
    required String targetId,
    required String eventId,
    required int rating,
    required String reviewText,
    required bool isAnonymous,
    String? eventName,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      debugPrint('Creating review for target: $targetId, event: $eventId');

      final response = await _supabase
          .from('reviews')
          .insert({
            'reviewer_id': userId,
            'target_id': targetId,
            'event_id': eventId,
            'rating': rating,
            'review_text': reviewText,
            'anonymous': isAnonymous,
            'reviewer_name': isAnonymous ? 'Anonymous' : null,
            'event_name': eventName,
          })
          .select()
          .single();

      debugPrint('Review created successfully: ${response['id']}');
      return response;
    } catch (e) {
      debugPrint('Error creating review: $e');
      return null;
    }
  }

  /// Get a specific review by ID
  Future<Map<String, dynamic>?> getReview(String reviewId) async {
    try {
      final response = await _supabase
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

  /// Update an existing review
  Future<bool> updateReview({
    required String reviewId,
    required int rating,
    required String reviewText,
    required bool isAnonymous,
  }) async {
    try {
      await _supabase.from('reviews').update({
        'rating': rating,
        'review_text': reviewText,
        'anonymous': isAnonymous,
        'reviewer_name': isAnonymous ? 'Anonymous' : null,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', reviewId);

      debugPrint('Review updated successfully: $reviewId');
      return true;
    } catch (e) {
      debugPrint('Error updating review: $e');
      return false;
    }
  }

  /// Delete a review
  Future<bool> deleteReview(String reviewId) async {
    try {
      await _supabase.from('reviews').delete().eq('id', reviewId);
      debugPrint('Review deleted successfully: $reviewId');
      return true;
    } catch (e) {
      debugPrint('Error deleting review: $e');
      return false;
    }
  }

  /// Find existing review by user for a specific target in an event
  Future<Map<String, dynamic>?> findExistingReview({
    required String targetId,
    required String eventId,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final response = await _supabase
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

  /// Get all reviews for a specific event
  Future<List<Map<String, dynamic>>> getEventReviews(String eventId) async {
    try {
      final response = await _supabase.from('reviews').select('''
        id,
        reviewer_id,
        target_id,
        rating,
        review_text,
        created_at,
        reviewer_name,
        reviewer_image,
        anonymous,
        profiles:reviewer_id(full_name, username, avatar_url)
      ''').eq('event_id', eventId).order('created_at', ascending: false);

      if (response is List) {
        return response.map((item) => item as Map<String, dynamic>).toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching event reviews: $e');
      return [];
    }
  }
}
