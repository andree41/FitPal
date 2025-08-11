import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math' as math;
import '../models/event_model.dart';
import 'package:sport_community_finder/services/notification_service.dart';

class EventService {
  final _supabase = Supabase.instance.client;
  final String _table = 'events';
  final NotificationService _notificationService = NotificationService();

  // Send notifications to community members about a new event
  Future<void> notifyCommunityAboutEvent(
      String communityName, String eventName, String eventId) async {
    try {
      // Get all members of the community
      final members = await _supabase
          .from('community_members')
          .select('user_id')
          .eq('community_id', communityName);

      if (members == null || members.isEmpty) {
        return;
      }

      // Prepare the notification message
      final message = 'New event: $eventName has been added to $communityName';

      // Send to each member
      for (var member in members) {
        final userId = member['user_id'];
        if (userId != _supabase.auth.currentUser!.id) {
          // Don't notify the creator
          await _notificationService.sendPushNotification(
            userId: userId,
            title: 'New Event in $communityName',
            body: message,
            data: {'event_id': eventId, 'type': 'new_event'},
          );
        }
      }
    } catch (e) {
      print('Error notifying community members: ${e.toString()}');
    }
  }

  // Notify users about event updates
  Future<void> notifyEventUpdate(String eventId, String eventName) async {
    try {
      // Get all users who joined this event
      final participants = await _supabase
          .from('event_participants')
          .select('user_id')
          .eq('event_id', eventId);

      if (participants == null || participants.isEmpty) {
        return;
      }

      // Send update notification to all participants
      for (var participant in participants) {
        final userId = participant['user_id'];
        if (userId != _supabase.auth.currentUser!.id) {
          // Don't notify the updater
          await _notificationService.sendPushNotification(
            userId: userId,
            title: 'Event Updated',
            body: '$eventName has been updated',
            data: {'event_id': eventId, 'type': 'event_update'},
          );
        }
      }
    } catch (e) {
      print('Error notifying about event update: ${e.toString()}');
    }
  }

  // Schedule event reminders - with permission handling
  Future<void> _scheduleEventReminder(
      String eventId, String eventName, DateTime eventDateTime) async {
    try {
      // Convert the UUID string to a unique integer ID for notifications
      final uniqueId =
          eventId.hashCode.abs() % 10000; // Keep within reasonable range

      // Try to schedule reminders, but handle permission issues gracefully
      try {
        // Schedule notification 1 day before
        await _notificationService.scheduleEventReminder(
          eventId: uniqueId * 3 + 1,
          eventName: eventName,
          eventDateTime: eventDateTime,
          minutesBefore: 24 * 60, // 1 day before
        );
      } catch (e) {
        print('Could not schedule 1-day reminder: $e');
        // Fall back to a non-exact notification if possible
        _scheduleNonExactReminder(eventName, eventDateTime, '1 day');
      }

      try {
        // Schedule notification 1 hour before
        await _notificationService.scheduleEventReminder(
          eventId: uniqueId * 3 + 2,
          eventName: eventName,
          eventDateTime: eventDateTime,
          minutesBefore: 60, // 1 hour before
        );
      } catch (e) {
        print('Could not schedule 1-hour reminder: $e');
        // Fall back to a non-exact notification if possible
        _scheduleNonExactReminder(eventName, eventDateTime, '1 hour');
      }

      try {
        // Schedule notification 30 minutes before
        await _notificationService.scheduleEventReminder(
          eventId: uniqueId * 3 + 3,
          eventName: eventName,
          eventDateTime: eventDateTime,
          minutesBefore: 30, // 30 minutes before
        );
      } catch (e) {
        print('Could not schedule 30-minute reminder: $e');
        // Fall back to a non-exact notification if possible
        _scheduleNonExactReminder(eventName, eventDateTime, '30 minutes');
      }
    } catch (e) {
      // Log the error but don't throw - notifications should be non-critical
      print('Error scheduling event reminders: $e');
    }
  }

  // Alternative method for non-exact reminders
  Future<void> _scheduleNonExactReminder(
      String eventName, DateTime eventDateTime, String timeDescription) async {
    try {
      // Just show a notification now about the upcoming event
      final notificationId = DateTime.now().millisecondsSinceEpoch % 100000;
      await _notificationService.showNotification(
        id: notificationId,
        title: 'Upcoming Event Reminder',
        body:
            'Event "$eventName" is scheduled for ${eventDateTime.toString()}. ($timeDescription before)',
        payload: 'event_reminder_fallback',
      );
    } catch (e) {
      print('Unable to show fallback notification: $e');
    }
  }

  // Create a new event
  Future<Map<String, dynamic>> createEvent(EventModel event) async {
    try {
      // Convert DateTime and TimeOfDay to the format expected by the database
      final dateTime = DateTime(
        event.date.year,
        event.date.month,
        event.date.day,
        event.time.hour,
        event.time.minute,
      );

      // Create the event data with column names matching the database schema
      final Map<String, dynamic> eventData = {
        'name': event.name,
        'category': event.sport,
        'description': event.description,
        'location': event.location,
        'date': dateTime.toIso8601String(),
        'capacity': event.capacity,
        'is_free': !event.isPaid,
        'price': event.isPaid ? event.price : null,
        'game_format': event.gameFormat,
        'activity_access': event.activityAccess,
        'skill_level': event.skillLevel,
        'activity_type': event.activityType,
        'image': event.imageUrl,
        'community_name': event.communityName ?? 'Community',
        'latitude': event.latitude,
        'longitude': event.longitude,
        'location_detected_at': event.locationDetectedAt?.toIso8601String(),
      };

      final response =
          await _supabase.from(_table).insert(eventData).select().single();

      // Try to schedule reminders but don't let it block event creation
      try {
        await _scheduleEventReminder(
            response['id'].toString(), event.name, dateTime);
      } catch (e) {
        print('Failed to schedule event reminders: $e');
        // Event creation should still succeed even if reminders fail
      }

      // Notify community members about the new event
      if (event.communityName != null) {
        try {
          await notifyCommunityAboutEvent(
              event.communityName!, event.name, response['id'].toString());
        } catch (e) {
          print('Failed to notify community members: $e');
          // Continue even if notification fails
        }
      }

      return response;
    } catch (e) {
      throw 'Failed to create event: ${e.toString()}';
    }
  }

  // Mark an event as completed and add to past events
  Future<Map<String, dynamic>> markEventAsComplete(
      String eventId, String userRole, String result) async {
    try {
      final userId = _supabase.auth.currentUser!.id;

      // Get event details
      final eventData = await getEvent(eventId);

      // Create past event entry
      final pastEventData = {
        'original_event_id': eventId,
        'user_id': userId,
        'name': eventData['name'],
        'image_url': eventData['image'] ?? eventData['image_url'] ?? '',
        'event_date': eventData['date'],
        'location': eventData['location'],
        'category': eventData['category'],
        'user_role': userRole,
        'user_result': result,
        'description': eventData['description'],
        'community_name': eventData['community_name'],
        'is_popular': eventData['is_popular'],
        'skill_level': eventData['skill_level'],
      };

      final response = await _supabase
          .from('past_events')
          .insert(pastEventData)
          .select()
          .single();

      // Send completion notification to event participants
      _sendEventCompletionNotifications(eventId, eventData['name'], userId);

      return response;
    } catch (e) {
      throw 'Failed to mark event as complete: ${e.toString()}';
    }
  }

  // Send notifications to event participants that the event is completed
  Future<void> _sendEventCompletionNotifications(
      String eventId, String eventName, String completedByUserId) async {
    try {
      // Get all participants except the one who marked it complete
      final participants = await _supabase
          .from('event_participants')
          .select('user_id')
          .eq('event_id', eventId)
          .neq('user_id', completedByUserId);

      if (participants == null || participants.isEmpty) {
        return;
      }

      // Get user who completed the event
      final userProfile = await _supabase
          .from('profiles')
          .select('full_name, username')
          .eq('id', completedByUserId)
          .single();

      final username =
          userProfile['full_name'] ?? userProfile['username'] ?? 'Someone';

      // Send notification to all participants
      for (var participant in participants) {
        final userId = participant['user_id'];

        await _notificationService.sendPushNotification(
          userId: userId,
          title: 'Event Completed',
          body: '$username marked "$eventName" as completed',
          data: {'event_id': eventId, 'type': 'event_completed'},
        );
      }

      // Also show a local notification
      // Use a more controlled range for notification ID
      final notificationId = eventId.hashCode.abs() % 100000;
      await _notificationService.showNotification(
        id: notificationId,
        title: 'Event Completed',
        body: 'You marked "$eventName" as completed',
        payload: 'event_completed_$eventId',
      );
    } catch (e) {
      print('Error sending completion notifications: ${e.toString()}');
    }
  }

  // Get a single event by ID
  Future<Map<String, dynamic>> getEvent(String eventId) async {
    try {
      final response =
          await _supabase.from(_table).select().eq('id', eventId).single();
      return response;
    } catch (e) {
      throw 'Failed to get event: ${e.toString()}';
    }
  }

  // Update an existing event
  Future<Map<String, dynamic>> updateEvent(
      String eventId, EventModel event) async {
    try {
      // Convert DateTime and TimeOfDay to the format expected by the database
      final dateTime = DateTime(
        event.date.year,
        event.date.month,
        event.date.day,
        event.time.hour,
        event.time.minute,
      );

      // Create the event data with column names matching the database schema
      final Map<String, dynamic> eventData = {
        'name': event.name,
        'category': event.sport,
        'description': event.description,
        'location': event.location,
        'date': dateTime.toIso8601String(),
        'capacity': event.capacity,
        'is_free': !event.isPaid,
        'price': event.isPaid ? event.price : null,
        'game_format': event.gameFormat,
        'activity_access': event.activityAccess,
        'skill_level': event.skillLevel,
        'activity_type': event.activityType,
        'image': event.imageUrl,
        'latitude': event.latitude,
        'longitude': event.longitude,
        'location_detected_at': event.locationDetectedAt?.toIso8601String(),
      };

      final response = await _supabase
          .from(_table)
          .update(eventData)
          .eq('id', eventId)
          .select()
          .single();

      // Try to cancel existing reminders but don't block on failure
      try {
        final uniqueId = eventId.hashCode.abs() % 10000;
        await _notificationService.cancelNotification(uniqueId * 3 + 1);
        await _notificationService.cancelNotification(uniqueId * 3 + 2);
        await _notificationService.cancelNotification(uniqueId * 3 + 3);
      } catch (e) {
        print('Failed to cancel existing reminders: $e');
      }

      // Try to schedule new reminders but don't block on failure
      try {
        await _scheduleEventReminder(eventId, event.name, dateTime);
      } catch (e) {
        print('Failed to schedule new reminders: $e');
      }

      // Notify participants about the update
      try {
        await notifyEventUpdate(eventId, event.name);
      } catch (e) {
        print('Failed to notify participants about update: $e');
      }

      return response;
    } catch (e) {
      throw 'Failed to update event: ${e.toString()}';
    }
  }

  // Delete an event
  Future<void> deleteEvent(String eventId) async {
    try {
      await _supabase.from(_table).delete().eq('id', eventId);

      // Cancel all event reminder notifications
      // Use a more controlled range for notification IDs
      final uniqueId = eventId.hashCode.abs() % 10000;
      await _notificationService.cancelNotification(uniqueId * 3 + 1);
      await _notificationService.cancelNotification(uniqueId * 3 + 2);
      await _notificationService.cancelNotification(uniqueId * 3 + 3);
    } catch (e) {
      throw 'Failed to delete event: ${e.toString()}';
    }
  }

  // Get all events with optional filters
  Future<List<Map<String, dynamic>>> getEvents({
    String? category,
    bool? showOnlyUpcoming,
    String? searchQuery,
    String? sortBy,
    double? userLat,
    double? userLng,
    double? maxDistance,
  }) async {
    try {
      print(
          "EventService: Getting events with filters - Category: $category, ShowOnlyUpcoming: $showOnlyUpcoming");

      // Start building the query - using explicit column selection for better performance
      var query = _supabase.from(_table).select('''
        id, name, category, description, location, date, 
        capacity, is_free, price, game_format, activity_access, 
        skill_level, activity_type, image, community_name,
        latitude, longitude, is_popular, created_at, created_by
      ''');

      // Apply filters first, then ordering
      if (category != null && category != 'All') {
        query = query.eq('category', category);
      }

      if (showOnlyUpcoming == true) {
        final now = DateTime.now().toIso8601String();
        query = query.gte('date', now);
      }

      // Execute the query without ordering first, then sort the results in memory
      final response = await query;
      print("EventService: Database returned ${response.length} events");

      // Convert to List<Map<String, dynamic>>
      List<Map<String, dynamic>> events =
          List<Map<String, dynamic>>.from(response);

      // Sort the results after fetching
      events.sort((a, b) {
        if (a['date'] != null && b['date'] != null) {
          final dateA = DateTime.parse(a['date']);
          final dateB = DateTime.parse(b['date']);
          // Sort by newest first (descending order)
          return dateB.compareTo(dateA);
        }
        return 0;
      });

      // Debug the query results
      if (events.isEmpty) {
        print('EventService: No events found from database query');
      } else {
        print(
            'EventService: Found ${events.length} events from database query. First event: ${events.isNotEmpty ? events[0]['name'] : "none"}');
      }

      // Calculate distances and set defaults
      for (var event in events) {
        // Calculate distance if location is provided
        if (userLat != null &&
            userLng != null &&
            event['latitude'] != null &&
            event['longitude'] != null) {
          event['distance'] = _calculateDistance(userLat, userLng,
              event['latitude'] as double, event['longitude'] as double);
        } else {
          event['distance'] = 0.0;
        }

        // Set other default values
        event['attendees'] ??= 0;
        event['organizer'] ??= 'Unknown';

        // Get the created_by user's name
        try {
          if (event['created_by'] != null) {
            final creatorProfile = await _supabase
                .from('profiles')
                .select('full_name, username')
                .eq('id', event['created_by'])
                .single();

            event['organizer'] = creatorProfile['full_name'] ??
                creatorProfile['username'] ??
                'Unknown';
          }
        } catch (e) {
          print('Error getting creator profile: $e');
        }
      }

      // Make sure all events have attendees count from event_participants table
      await _populateAttendeeCounts(events);

      // Apply distance filter if needed
      if (maxDistance != null) {
        events.removeWhere(
            (event) => (event['distance'] ?? 999999.0) > maxDistance);
      }

      // Apply search filtering in Dart if needed
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final query = searchQuery.toLowerCase();
        return events.where((event) {
          return event['name'].toString().toLowerCase().contains(query) ||
              (event['description'] != null &&
                  event['description']
                      .toString()
                      .toLowerCase()
                      .contains(query)) ||
              event['location'].toString().toLowerCase().contains(query) ||
              event['category'].toString().toLowerCase().contains(query);
        }).toList();
      }

      return events;
    } catch (e) {
      print('EventService: Detailed error in getEvents: $e');
      throw 'Failed to fetch events: ${e.toString()}';
    }
  }

  // Helper method to populate attendee counts for all events
  Future<void> _populateAttendeeCounts(
      List<Map<String, dynamic>> events) async {
    for (var event in events) {
      try {
        final eventId = event['id'];
        if (eventId != null) {
          // Count participants based on event_participants table
          final participantsResponse = await _supabase
              .from('event_participants')
              .select('id')
              .eq('event_id', eventId);

          // Update attendees count
          event['attendees'] = participantsResponse.length;
        }
      } catch (e) {
        // Keep default count if error occurs
        print('Error getting attendee count for event ${event['id']}: $e');
      }
    }
  }

  // Calculate distance between two points using Haversine formula
  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    // Earth's radius in miles
    const double earthRadius = 3958.8; // miles (6371.0 km)

    // Convert degrees to radians
    final dLat = _degreesToRadians(lat2 - lat1);
    final dLon = _degreesToRadians(lon2 - lon1);

    // Haversine formula calculation
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degreesToRadians(lat1)) *
            math.cos(_degreesToRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    final distance = earthRadius * c;

    // Return rounded distance to 1 decimal place
    return double.parse(distance.toStringAsFixed(1));
  }

  // Helper method to convert degrees to radians
  double _degreesToRadians(double degrees) {
    return degrees * (math.pi / 180);
  }

  // Join an event and set reminders
  Future<void> joinEvent(String eventId) async {
    try {
      final userId = _supabase.auth.currentUser!.id;

      // Get event details for the notification
      final eventData = await getEvent(eventId);
      final eventName = eventData['name'];
      final eventDate = DateTime.parse(eventData['date']);

      // Check if the user has already joined
      final existing = await _supabase
          .from('event_participants')
          .select()
          .eq('event_id', eventId)
          .eq('user_id', userId);

      // If not already joined, add them to participants
      if (existing.isEmpty) {
        await _supabase.from('event_participants').insert({
          'event_id': eventId,
          'user_id': userId,
          'registered_at': DateTime.now()
              .toIso8601String(), // Changed from joined_at to match schema
          'status': 'registered', // Added to match schema
        });

        // Notify the event creator
        final creatorId = eventData['creator_id'] ?? eventData['created_by'];
        if (creatorId != null && creatorId != userId) {
          // Get user profile to include their name in notification
          final userProfile = await _supabase
              .from('profiles')
              .select('username')
              .eq('id', userId)
              .single();

          final username = userProfile['username'] ?? 'A user';

          await _notificationService.sendPushNotification(
            userId: creatorId,
            title: 'New Event Participant',
            body: '$username has joined your event: $eventName',
            data: {'event_id': eventId, 'type': 'new_participant'},
          );
        }
      }

      // Schedule reminders when a user joins an event - pass eventId as string
      // But don't let it block joining if it fails
      try {
        await _scheduleEventReminder(eventId, eventName, eventDate);
      } catch (e) {
        print('Failed to schedule reminders for joined event: $e');
      }
    } catch (e) {
      throw 'Failed to join event: ${e.toString()}';
    }
  }

  // Leave an event
  Future<void> leaveEvent(String eventId) async {
    try {
      final userId = _supabase.auth.currentUser!.id;

      // Remove from event_participants
      await _supabase
          .from('event_participants')
          .delete()
          .eq('event_id', eventId)
          .eq('user_id', userId);

      // Cancel event reminders
      // Use a more controlled range for notification IDs
      final uniqueId = eventId.hashCode.abs() % 10000;
      await _notificationService.cancelNotification(uniqueId * 3 + 1);
      await _notificationService.cancelNotification(uniqueId * 3 + 2);
      await _notificationService.cancelNotification(uniqueId * 3 + 3);

      // Get event details for notification
      final eventData = await getEvent(eventId);
      final eventName = eventData['name'];
      final creatorId = eventData['creator_id'] ?? eventData['created_by'];

      // Notify the event creator
      if (creatorId != null && creatorId != userId) {
        // Get user profile
        final userProfile = await _supabase
            .from('profiles')
            .select('username')
            .eq('id', userId)
            .single();

        final username = userProfile['username'] ?? 'A user';

        await _notificationService.sendPushNotification(
          userId: creatorId,
          title: 'Event Participant Left',
          body: '$username has left your event: $eventName',
          data: {'event_id': eventId, 'type': 'participant_left'},
        );
      }
    } catch (e) {
      throw 'Failed to leave event: ${e.toString()}';
    }
  }

  // Check if user joined an event
  Future<bool> hasJoinedEvent(String eventId) async {
    try {
      final userId = _supabase.auth.currentUser!.id;

      final response = await _supabase
          .from('event_participants')
          .select()
          .eq('event_id', eventId)
          .eq('user_id', userId);

      return response.isNotEmpty;
    } catch (e) {
      print('Error checking if user joined event: ${e.toString()}');
      return false;
    }
  }

  // Get participants of an event
  Future<List<Map<String, dynamic>>> getEventParticipants(
      String eventId) async {
    try {
      final response = await _supabase
          .from('event_participants')
          .select('*, profiles:user_id(*)')
          .eq('event_id', eventId);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error getting event participants: ${e.toString()}');
      return [];
    }
  }
}
