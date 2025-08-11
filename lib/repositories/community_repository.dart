import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';

class CommunityRepository {
  final _supabase = Supabase.instance.client;

  // Submit a rating for a community
  Future<void> submitRating({
    required String communityId,
    required double rating,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Check if user has already rated this community
      final existingRatingResponse = await _supabase
          .from('community_ratings')
          .select()
          .eq('community_id', communityId)
          .eq('user_id', userId)
          .maybeSingle();

      if (existingRatingResponse != null) {
        // Update existing rating
        await _supabase
            .from('community_ratings')
            .update({'rating': rating})
            .eq('community_id', communityId)
            .eq('user_id', userId);
      } else {
        // Insert new rating
        await _supabase.from('community_ratings').insert({
          'community_id': communityId,
          'user_id': userId,
          'rating': rating,
        });
      }

      // Calculate average rating and update community
      await _updateCommunityAverageRating(communityId);
    } catch (e) {
      debugPrint('Error submitting rating: $e');
      rethrow;
    }
  }

  // Calculate and update the average rating for a community
  Future<void> _updateCommunityAverageRating(String communityId) async {
    try {
      // Get all ratings for this community
      final ratingsResponse = await _supabase
          .from('community_ratings')
          .select('rating')
          .eq('community_id', communityId);

      if (ratingsResponse.isEmpty) {
        // No ratings yet
        await _supabase
            .from('communities')
            .update({'rating': 0}).eq('id', communityId);
        return;
      }

      // Calculate average rating
      double totalRating = 0;
      for (var ratingData in ratingsResponse) {
        totalRating += (ratingData['rating'] as num).toDouble();
      }
      double averageRating = totalRating / ratingsResponse.length;

      // Round to one decimal place for display
      averageRating = double.parse(averageRating.toStringAsFixed(1));

      // Update community with new average rating
      await _supabase
          .from('communities')
          .update({'rating': averageRating}).eq('id', communityId);
    } catch (e) {
      debugPrint('Error updating average rating: $e');
      // Don't rethrow as this is a background operation
    }
  }

  // Get user's current rating for a community
  Future<double?> getUserRating({
    required String communityId,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;

      final response = await _supabase
          .from('community_ratings')
          .select('rating')
          .eq('community_id', communityId)
          .eq('user_id', userId)
          .maybeSingle();

      return response != null ? (response['rating'] as num).toDouble() : null;
    } catch (e) {
      debugPrint('Error getting user rating: $e');
      return null;
    }
  }

  // Create the community_ratings table if it doesn't exist
  Future<void> ensureCommunityRatingsTableExists() async {
    try {
      // Check if table exists by trying to select from it
      await _supabase.from('community_ratings').select().limit(1);
      debugPrint('community_ratings table exists');
    } catch (e) {
      debugPrint('Error checking community_ratings table: $e');
      try {
        // Create the table if it doesn't exist
        await _supabase.rpc('create_community_ratings_table');
        debugPrint('Created community_ratings table');
      } catch (e) {
        debugPrint('Error creating community_ratings table: $e');
      }
    }
  }
}
