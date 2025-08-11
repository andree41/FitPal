import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PastEventsService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Get past events for current user
  Future<List<Map<String, dynamic>>> getUserPastEvents() async {
    try {
      final userId = _supabase.auth.currentUser!.id;

      final response = await _supabase.from('past_events').select('''
            id,
            original_event_id,
            name,
            image_url,
            event_date,
            location,
            category,
            user_role,
            user_result,
            description,
            created_at,
            community_name,
            is_popular,
            skill_level
          ''').eq('user_id', userId).order('event_date', ascending: false);

      if (response is List) {
        return response.map((event) {
          // Convert Supabase date format to a more readable format
          final DateTime eventDate = DateTime.parse(event['event_date']);
          final String formattedDate =
              '${_getMonthName(eventDate.month)} ${eventDate.day}, ${eventDate.year}';

          return {
            'id': event['id'],
            'originalEventId': event['original_event_id'],
            'name': event['name'],
            'image': event['image_url'],
            'date': formattedDate,
            'rawDate': event['event_date'],
            'location': event['location'],
            'category': event['category'],
            'role': event['user_role'],
            'result': event['user_result'],
            'description': event['description'],
            'communityName': event['community_name'],
            'isPopular': event['is_popular'] ?? false,
            'skillLevel': event['skill_level'],
          };
        }).toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching past events: $e');
      return [];
    }
  }

  // Helper method to convert month number to name
  String _getMonthName(int month) {
    const List<String> months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return months[month - 1];
  }

  // Add a past event
  Future<bool> addPastEvent(Map<String, dynamic> eventData) async {
    try {
      await _supabase.from('past_events').insert({
        'user_id': _supabase.auth.currentUser!.id,
        'name': eventData['name'],
        'image_url': eventData['image'],
        'event_date': eventData['rawDate'] ?? DateTime.now().toIso8601String(),
        'location': eventData['location'],
        'category': eventData['category'],
        'user_role': eventData['role'],
        'user_result': eventData['result'],
        'description': eventData['description'],
        'community_name': eventData['communityName'],
        'is_popular': eventData['isPopular'] ?? false,
        'skill_level': eventData['skillLevel'],
        'original_event_id': eventData['originalEventId'],
      });
      return true;
    } catch (e) {
      debugPrint('Error adding past event: $e');
      return false;
    }
  }

  // Update a past event
  Future<bool> updatePastEvent(
      String eventId, Map<String, dynamic> eventData) async {
    try {
      await _supabase.from('past_events').update({
        'name': eventData['name'],
        'image_url': eventData['image'],
        'event_date': eventData['rawDate'],
        'location': eventData['location'],
        'category': eventData['category'],
        'user_role': eventData['role'],
        'user_result': eventData['result'],
        'description': eventData['description'],
      }).eq('id', eventId);
      return true;
    } catch (e) {
      debugPrint('Error updating past event: $e');
      return false;
    }
  }

  // Delete a past event and associated reviews
  Future<bool> deletePastEvent(String eventId) async {
    try {
      debugPrint('🗑️ Deleting past event with ID: $eventId');

      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        debugPrint('❌ No authenticated user found');
        return false;
      }

      // Get event info to check related data
      final event = await _supabase
          .from('past_events')
          .select('id, original_event_id, user_id')
          .eq('id', eventId)
          .eq('user_id', userId)
          .maybeSingle();

      if (event == null) {
        debugPrint('⚠️ Event not found or does not belong to current user');
        return false;
      }

      // Start a transaction
      try {
        // Get associated reviews - but only those created by this user for this event
        if (event['original_event_id'] != null) {
          final originalEventId = event['original_event_id'];
          debugPrint(
              '🔍 Finding associated reviews for original event: $originalEventId');

          final associatedReviews = await _supabase
              .from('reviews')
              .select('id')
              .eq('event_id', originalEventId)
              .eq('reviewer_id', userId);

          // Delete associated reviews
          if (associatedReviews.isNotEmpty) {
            debugPrint(
                '🗑️ Deleting ${associatedReviews.length} associated reviews');

            // Extract review IDs
            final reviewIds = associatedReviews.map((r) => r['id']).toList();

            // Delete reviews one by one or in batch, depending on Supabase capabilities
            for (var reviewId in reviewIds) {
              await _supabase.from('reviews').delete().eq('id', reviewId);
            }

            debugPrint('✅ Associated reviews deleted successfully');
          }
        }

        // Delete the past event record
        await _supabase.from('past_events').delete().eq('id', eventId);
        debugPrint('✅ Past event deleted successfully');

        return true;
      } catch (e) {
        debugPrint('❌ Error in deletion transaction: $e');
        return false;
      }
    } catch (e) {
      debugPrint('❌ Error deleting past event: $e');
      return false;
    }
  }
}
