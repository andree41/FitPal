import 'package:flutter/foundation.dart';
import 'package:sport_community_finder/services/notification_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RsvpService {
  final _supabase = Supabase.instance.client;

  final _notificationService = NotificationService();

  // Get RSVP status for current user and event
  Future<Map<String, dynamic>?> getUserRsvp(String eventId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;

      final response = await _supabase
          .from('rsvp')
          .select()
          .eq('event_id', eventId)
          .eq('user_id', userId)
          .maybeSingle();

      return response;
    } catch (e) {
      debugPrint('Error getting RSVP: $e');
      return null;
    }
  }

  // Create a new RSVP
  Future<Map<String, dynamic>?> createRsvp({
    required String eventId,
    required String status,
    int additionalGuests = 0,
    String? note,
    bool notifyMe = true,
    String? skillLevel,
    String? gameFormat,
    int? age,
    String? gender,
    bool? haveEquipment,
    bool? acceptWeatherPolicy,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User is not authenticated');

      // Check if RSVP already exists
      final existing = await getUserRsvp(eventId);
      if (existing != null) {
        // Update existing RSVP instead of creating new
        return updateRsvp(
          rsvpId: existing['id'],
          status: status,
          additionalGuests: additionalGuests,
          note: note,
          notifyMe: notifyMe,
          skillLevel: skillLevel,
          gameFormat: gameFormat,
          age: age,
          gender: gender,
          haveEquipment: haveEquipment,
          acceptWeatherPolicy: acceptWeatherPolicy,
        );
      }

      final now = DateTime.now().toIso8601String();

      final response = await _supabase
          .from('rsvp')
          .insert({
            'event_id': eventId,
            'user_id': userId,
            'status': status,
            'additional_guests': additionalGuests,
            'note': note,
            'notify_me': notifyMe,
            'skill_level': skillLevel,
            'game_format': gameFormat,
            'age': age,
            'gender': gender,
            'have_equipment': haveEquipment,
            'accept_weather_policy': acceptWeatherPolicy,
            'created_at': now,
            'updated_at': now,
          })
          .select()
          .single();

      // Show notification when RSVP is created
      if (notifyMe) {
        final notificationService = NotificationService();
        await notificationService.showNotification(
          id: eventId.hashCode,
          title: 'RSVP Confirmed',
          body: 'You have successfully RSVP\'d to the event',
          payload: 'event_$eventId',
        );
      }

      return response;
    } catch (e) {
      debugPrint('Error creating RSVP: $e');
      return null;
    }
  }

  // Update an existing RSVP
  Future<Map<String, dynamic>?> updateRsvp({
    required String rsvpId,
    String? status,
    int? additionalGuests,
    String? note,
    bool? notifyMe,
    String? skillLevel,
    String? gameFormat,
    int? age,
    String? gender,
    bool? haveEquipment,
    bool? acceptWeatherPolicy,
  }) async {
    try {
      final updateData = <String, dynamic>{
        'updated_at': DateTime.now().toIso8601String(),
      };

      // Only include fields that are provided
      if (status != null) updateData['status'] = status;
      if (additionalGuests != null)
        updateData['additional_guests'] = additionalGuests;
      if (note != null) updateData['note'] = note;
      if (notifyMe != null) updateData['notify_me'] = notifyMe;
      if (skillLevel != null) updateData['skill_level'] = skillLevel;
      if (gameFormat != null) updateData['game_format'] = gameFormat;
      if (age != null) updateData['age'] = age;
      if (gender != null) updateData['gender'] = gender;
      if (haveEquipment != null) updateData['have_equipment'] = haveEquipment;
      if (acceptWeatherPolicy != null)
        updateData['accept_weather_policy'] = acceptWeatherPolicy;

      final response = await _supabase
          .from('rsvp')
          .update(updateData)
          .eq('id', rsvpId)
          .select()
          .single();

      return response;
    } catch (e) {
      debugPrint('Error updating RSVP: $e');
      return null;
    }
  }

  // Delete an RSVP
  Future<bool> deleteRsvp(String rsvpId) async {
    try {
      await _supabase.from('rsvp').delete().eq('id', rsvpId);
      return true;
    } catch (e) {
      debugPrint('Error deleting RSVP: $e');
      return false;
    }
  }

  // Get all RSVPs for an event
  Future<List<Map<String, dynamic>>> getEventRsvps(String eventId) async {
    try {
      final response = await _supabase
          .from('rsvp')
          .select('*, profiles!inner(full_name, avatar_url)')
          .eq('event_id', eventId)
          .order('created_at');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting event RSVPs: $e');
      return [];
    }
  }

  // Get count of RSVPs by status for an event
  Future<Map<String, int>> getEventRsvpCounts(String eventId) async {
    try {
      final response = await _supabase
          .from('rsvp')
          .select('status, count')
          .eq('event_id', eventId)
          .select('status, count:count(*)');

      final counts = {'Going': 0, 'Maybe': 0, 'Not Going': 0};

      for (final item in response) {
        final status = item['status'] as String?;
        final count = item['count'] as int?;
        if (status != null && count != null) {
          counts[status] = count;
        }
      }

      return counts;
    } catch (e) {
      debugPrint('Error getting RSVP counts: $e');
      return {'Going': 0, 'Maybe': 0, 'Not Going': 0};
    }
  }

  // Check if current user has RSVP'd to an event
  Future<bool> hasUserRsvp(String eventId) async {
    final rsvp = await getUserRsvp(eventId);
    return rsvp != null;
  }

  // Get all user's RSVPs (for My Events screen)
  Future<List<Map<String, dynamic>>> getUserRsvps(
      {bool onlyGoing = false}) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return [];

      var query = _supabase.from('rsvp').select('''*, 
          events:event_id(name, date, image, location, description),
          profiles:user_id(full_name, avatar_url)
        ''').eq('user_id', userId);

      if (onlyGoing) {
        query = query.eq('status', 'Going');
      }

      final response = await query.order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting user RSVPs: $e');
      return [];
    }
  }

  // Send RSVP for the event directly from RSVP screen
  Future<bool> sendRsvp({
    required String eventId,
    required String status,
    required int additionalGuests,
    required String? notes,
    required bool notifyMe,
    required String? skillLevel,
    required String? gameFormat,
    int? age,
    String? gender,
    bool? haveEquipment,
    bool? acceptWeatherPolicy,
  }) async {
    try {
      final result = await createRsvp(
        eventId: eventId,
        status: status,
        additionalGuests: additionalGuests,
        note: notes,
        notifyMe: notifyMe,
        skillLevel: skillLevel,
        gameFormat: gameFormat,
        age: age,
        gender: gender,
        haveEquipment: haveEquipment,
        acceptWeatherPolicy: acceptWeatherPolicy,
      );

      return result != null;
    } catch (e) {
      debugPrint('Error sending RSVP: $e');
      return false;
    }
  }
}
