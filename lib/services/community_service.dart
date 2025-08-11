import 'package:sport_community_finder/repositories/notification_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';
import 'package:sport_community_finder/services/notification_service.dart';
import 'dart:math';

class CommunityService {
  // Singleton pattern
  static final CommunityService _instance = CommunityService._internal();
  factory CommunityService() => _instance;
  CommunityService._internal() {
    // Listen for auth state changes to reload communities
    _supabase.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.signedIn) {
        // Reload communities when user signs in
        loadUserCommunities();
      } else if (data.event == AuthChangeEvent.signedOut) {
        // Clear communities when user signs out
        _joinedCommunities.clear();
        _pendingRequests.clear();
      }
    });
  }

  final _supabase = Supabase.instance.client;

  // In-memory cache of joined communities
  static final List<Map<String, dynamic>> _joinedCommunities = [];
  static final List<String> _pendingRequests = [];

  // Initialize service - call this when app starts
  Future<void> initialize() async {
    if (_supabase.auth.currentUser != null) {
      await loadUserCommunities();
    }
  }

  // Get joined communities
  Future<List<Map<String, dynamic>>> getJoinedCommunities() async {
    try {
      // Refresh the joined communities from the database
      await loadUserCommunities();
      return List.from(_joinedCommunities);
    } catch (e) {
      debugPrint('Error getting joined communities: $e');
      return [];
    }
  }

  // Check if user has joined a community
  bool isJoined(String communityId) {
    return _joinedCommunities
        .any((community) => community['id'] == communityId);
  }

  // Check if user has a pending join request
  bool isRequestPending(String communityId) {
    return _pendingRequests.contains(communityId);
  }

  // Join a community
  Future<void> joinCommunity(Map<String, dynamic> community) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final communityId = community['id'];

      if (isJoined(communityId)) {
        return; // Already joined, nothing to do
      }

      // Add record to community_members table
      await _supabase.from('community_members').insert({
        'community_id': communityId,
        'user_id': userId,
        'role': 'member' // Default role is member
      });

      // Update the community members count
      await _supabase.from('communities').update(
          {'members': (community['members'] ?? 0) + 1}).eq('id', communityId);

      // Update local cache
      _joinedCommunities.add(Map.from(community));

      // Remove from pending requests if it was there
      if (_pendingRequests.contains(communityId)) {
        _pendingRequests.remove(communityId);
      }

      // Refresh communities data after joining
      loadUserCommunities();

      debugPrint('Successfully joined community: $communityId');
    } catch (e) {
      debugPrint('Error joining community: $e');
      rethrow;
    }
  }

  // Leave a community
  Future<void> leaveCommunity(String communityId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Remove from community_members table
      await _supabase
          .from('community_members')
          .delete()
          .eq('community_id', communityId)
          .eq('user_id', userId);

      // Get the community to update member count
      final communityResponse = await _supabase
          .from('communities')
          .select()
          .eq('id', communityId)
          .limit(1)
          .single();

      if (communityResponse != null) {
        // Decrease members count (ensure it doesn't go below 0)
        int updatedCount = (communityResponse['members'] ?? 1) - 1;
        if (updatedCount < 0) updatedCount = 0;

        await _supabase
            .from('communities')
            .update({'members': updatedCount}).eq('id', communityId);
      }

      // Update local cache
      _joinedCommunities
          .removeWhere((community) => community['id'] == communityId);

      // Send notification to user
      final notificationService = NotificationService();
      await notificationService.showNotification(
        id: communityId.hashCode,
        title: 'Community Left',
        body: 'You left the community',
        payload: 'community_$communityId',
      );

      debugPrint('Successfully left community: $communityId');
    } catch (e) {
      debugPrint('Error leaving community: $e');
      rethrow;
    }
  }

  // Request to join a community
  void requestToJoin(Map<String, dynamic> community) {
    if (!_pendingRequests.contains(community['id'])) {
      _pendingRequests.add(community['id']);
      // Remove _saveToStorage() call
    }
  }

  // Cancel join request
  void cancelRequest(String communityId) {
    _pendingRequests.remove(communityId);
    // Remove _saveToStorage() call
  }

  // Create a new community
  Future<Map<String, dynamic>> createCommunity(
      Map<String, dynamic> communityData) async {
    try {
      // Get current user ID
      final String? userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Extract coordinates if present (make sure they're not added directly to the DB fields)
      final latitude = communityData.remove('latitude');
      final longitude = communityData.remove('longitude');
      final locationDetectedAt = communityData.remove('location_detected_at');

      // Add these back in a format that matches your database schema
      if (latitude != null && longitude != null) {
        // Use separate columns
        communityData['latitude'] = latitude;
        communityData['longitude'] = longitude;
        communityData['location_detected_at'] = locationDetectedAt;
      }

      // Make sure we're not trying to insert a 'coordinates' field
      if (communityData.containsKey('coordinates')) {
        // If for some reason there's a coordinates field, remove it
        communityData.remove('coordinates');
      }

      // Prepare data for insertion
      final dataToInsert = {
        ...communityData,
        'user_id': userId,
        'members': 1, // Start with creator as the first member
      };

      // Remove any id that might have been set locally
      dataToInsert.remove('id');

      // Validate required fields
      if (dataToInsert['name'] == null ||
          dataToInsert['name'].toString().isEmpty) {
        throw Exception('Community name is required');
      }
      if (dataToInsert['category'] == null ||
          dataToInsert['category'].toString().isEmpty) {
        throw Exception('Category is required');
      }
      if (dataToInsert['image'] == null ||
          dataToInsert['image'].toString().isEmpty) {
        throw Exception('Image is required');
      }
      if (dataToInsert['location'] == null ||
          dataToInsert['location'].toString().isEmpty) {
        throw Exception('Location is required');
      }

      // Print debug info
      debugPrint('Attempting to create community with data: $dataToInsert');

      Map<String, dynamic> newCommunity;

      // Use a transaction-like approach where we create the community first,
      // then add the membership record with organizer role
      try {
        // Step 1: Create the community
        final response =
            await _supabase.from('communities').insert(dataToInsert).select();

        if (response.isEmpty) {
          throw Exception('Failed to create community: empty response');
        }

        newCommunity = response[0];
        debugPrint(
            'Community created successfully with ID: ${newCommunity['id']}');

        // Step 2: Create the organizer membership record with EXPLICIT role value
        // Use upsert with onConflict to ensure the role is set properly
        final memberData = {
          'user_id': userId,
          'community_id': newCommunity['id'],
          'role': 'organizer', // Explicitly set the role
        };

        debugPrint('Assigning organizer role with data: $memberData');

        final memberResponse = await _supabase
            .from('community_members')
            .upsert(memberData, onConflict: 'user_id,community_id')
            .select();

        // Verify member creation was successful
        if (memberResponse.isEmpty) {
          debugPrint('Warning: Member record created but no response returned');
        } else {
          debugPrint(
              'Member record created with role: ${memberResponse[0]['role']}');
        }

        // Double-check that the role was properly assigned
        final checkResponse = await _supabase
            .from('community_members')
            .select()
            .eq('user_id', userId)
            .eq('community_id', newCommunity['id'])
            .single();

        debugPrint('Verified member role: ${checkResponse['role']}');

        // If the role is not organizer, try to update it directly
        if (checkResponse['role'] != 'organizer') {
          debugPrint('Role mismatch detected - attempting to fix');

          await _supabase
              .from('community_members')
              .update({'role': 'organizer'})
              .eq('user_id', userId)
              .eq('community_id', newCommunity['id']);
        }

        debugPrint('Organizer role assignment completed');

        // Add to joined communities since the creator is automatically a member
        joinCommunity(newCommunity);

        // After community is created successfully
        final notificationService = NotificationService();
        await notificationService.showNotification(
          id: newCommunity['id'].hashCode,
          title: 'Community Created',
          body: 'Your community ${newCommunity['name']} is now active!',
          payload: 'community_${newCommunity['id']}',
        );

        // Also save to database notifications
        await NotificationRepository.createNotification(
          userId: userId,
          type: 'community_created',
          content: 'You created the community ${newCommunity['name']}',
          relatedId: newCommunity['id'],
        );

        return newCommunity;
      } on PostgrestException catch (e) {
        // More specific Supabase error handling
        debugPrint('PostgrestException: ${e.code}, ${e.message}, ${e.details}');
        throw Exception('Database error: ${e.message}');
      }
    } catch (e) {
      debugPrint('Error creating community: $e');
      rethrow;
    }
  }

  // Check if user is an organizer of a community
  Future<bool> isOrganizer(String communityId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;

      debugPrint(
          'Checking organizer status for user $userId in community $communityId');

      final response = await _supabase
          .from('community_members')
          .select()
          .eq('community_id', communityId)
          .eq('user_id', userId)
          .limit(1);

      // First check if the user is a member at all
      if (response.isEmpty) {
        debugPrint('User is not a member of this community');
        return false;
      }

      // Check the role
      final memberData = response[0];
      final role = memberData['role']?.toString().toLowerCase() ?? '';

      debugPrint('User role in community: $role');

      // If the user is the creator but somehow not an organizer, fix it
      if (role != 'organizer') {
        // Try to get the community to check creator
        final communityResponse = await _supabase
            .from('communities')
            .select('user_id')
            .eq('id', communityId)
            .limit(1);

        if (communityResponse.isNotEmpty &&
            communityResponse[0]['user_id'] == userId) {
          debugPrint('User is the creator but not organizer - fixing role');

          try {
            await _supabase
                .from('community_members')
                .update({'role': 'organizer'})
                .eq('user_id', userId)
                .eq('community_id', communityId);

            debugPrint('Fixed: User is now an organizer');
            return true;
          } catch (e) {
            debugPrint('Failed to fix organizer role: $e');
          }
        }
      }

      return role == 'organizer';
    } catch (e) {
      debugPrint('Error checking organizer status: $e');
      return false;
    }
  }

  // Get all communities
  Future<List<Map<String, dynamic>>> getAllCommunities() async {
    try {
      final response = await _supabase
          .from('communities')
          .select()
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching communities: $e');
      rethrow;
    }
  }

  // Update an existing community
  Future<Map<String, dynamic>> updateCommunity(
      String communityId, Map<String, dynamic> updates) async {
    try {
      final userId = await _authenticatedUserId();

      // Extract coordinates if present
      final latitude = updates.remove('latitude');
      final longitude = updates.remove('longitude');
      final locationDetectedAt = updates.remove('location_detected_at');

      // Add these back in a format that matches your database schema
      if (latitude != null && longitude != null) {
        // Use separate columns
        updates['latitude'] = latitude;
        updates['longitude'] = longitude;
        updates['location_detected_at'] = locationDetectedAt;
      }

      // Make sure we're not trying to update a 'coordinates' field
      if (updates.containsKey('coordinates')) {
        // If for some reason there's a coordinates field, remove it
        updates.remove('coordinates');
      }

      // Validate required fields
      if (updates.containsKey('name') &&
          (updates['name'] == null || updates['name'].toString().isEmpty)) {
        throw Exception('Community name is required');
      }
      if (updates.containsKey('location') &&
          (updates['location'] == null ||
              updates['location'].toString().isEmpty)) {
        throw Exception('Location is required');
      }

      debugPrint('Updating community $communityId with data: $updates');

      // First check if user is an organizer
      final isUserOrganizer = await isOrganizer(communityId);
      if (!isUserOrganizer) {
        throw Exception('Only organizers can update communities');
      }

      // Now update the community
      final response = await _supabase
          .from('communities')
          .update(updates)
          .eq('id', communityId)
          .select();

      if (response.isEmpty) {
        throw Exception('Failed to update community or not found');
      }

      final updatedCommunity = response[0];

      // Update the community in joined communities list
      final index =
          _joinedCommunities.indexWhere((c) => c['id'] == communityId);
      if (index != -1) {
        _joinedCommunities[index] = updatedCommunity;
      }

      return updatedCommunity;
    } on PostgrestException catch (e) {
      debugPrint('PostgrestException: ${e.code}, ${e.message}, ${e.details}');
      throw Exception('Database error: ${e.message}');
    } catch (e) {
      debugPrint('Error updating community: $e');
      rethrow;
    }
  }

  // Delete a community
  Future<void> deleteCommunity(String communityId) async {
    try {
      final userId = await _authenticatedUserId();

      // First check if user is an organizer
      final isUserOrganizer = await isOrganizer(communityId);
      if (!isUserOrganizer) {
        throw Exception('Only organizers can delete communities');
      }

      debugPrint('Starting community deletion process for ID: $communityId');
      bool deleted = false;

      // First try using the RPC function if available
      try {
        await _supabase.rpc('delete_community_with_related_records', params: {
          'community_id': communityId,
        });
        debugPrint('Community deleted using RPC function');
        deleted = true;
      } catch (e) {
        debugPrint('RPC deletion failed, falling back to manual deletion: $e');
      }

      // If RPC failed, perform manual deletion with proper error handling
      if (!deleted) {
        debugPrint('Starting manual deletion sequence');

        try {
          // 1. Delete all members of the community
          await _supabase
              .from('community_members')
              .delete()
              .eq('community_id', communityId);
          debugPrint('Community members deleted');

          // 2. Delete any events associated with the community (if they exist)
          try {
            await _supabase
                .from('events')
                .delete()
                .eq('community_id', communityId);
            debugPrint('Community events deleted');
          } catch (e) {
            debugPrint('Note: Event deletion skipped: $e');
            // Continue with deletion even if events can't be deleted
          }

          // 3. Finally delete the community itself
          final result = await _supabase
              .from('communities')
              .delete()
              .eq('id', communityId)
              .select();

          if (result.isEmpty) {
            throw Exception('Community not found or already deleted');
          }

          debugPrint('Community successfully deleted');
          deleted = true;
        } catch (e) {
          throw Exception('Failed to delete community records: $e');
        }
      }

      if (deleted) {
        // Remove from joined communities
        _joinedCommunities.removeWhere((c) => c['id'] == communityId);
      } else {
        throw Exception('Failed to delete community through any method');
      }
    } on PostgrestException catch (e) {
      debugPrint('PostgrestException: ${e.code}, ${e.message}, ${e.details}');
      throw Exception('Database error: ${e.message}');
    } catch (e) {
      debugPrint('Error deleting community: $e');
      rethrow;
    }
  }

  // Get community by ID
  Future<Map<String, dynamic>?> getCommunity(String communityId) async {
    try {
      final response = await _supabase
          .from('communities')
          .select()
          .eq('id', communityId)
          .single();

      return response;
    } catch (e) {
      debugPrint('Error fetching community: $e');
      return null;
    }
  }

  // Get user role in a community
  Future<String?> getUserRoleInCommunity(String communityId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;

      final response = await _supabase
          .from('community_members')
          .select('role')
          .eq('community_id', communityId)
          .eq('user_id', userId)
          .limit(1)
          .single();

      return response['role'];
    } catch (e) {
      debugPrint('Error fetching user role: $e');
      return null;
    }
  }

  // Add additional method to get all members with roles
  Future<List<Map<String, dynamic>>> getCommunityMembers(
      String communityId) async {
    try {
      final response = await _supabase
          .from('community_members')
          .select('*, profiles:user_id(username, avatar_url)')
          .eq('community_id', communityId)
          .order('role', ascending: true)
          .order('joined_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching community members: $e');
      return [];
    }
  }

  // Rate a community (only for members)
  Future<void> rateCommunity(String communityId, double rating) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Check if user is a member of this community
      final isMember = isJoined(communityId);
      if (!isMember) {
        throw Exception('Only members can rate communities');
      }

      // Get current community data
      final community = await getCommunity(communityId);
      if (community == null) {
        throw Exception('Community not found');
      }

      // Simplification: Just update the rating directly in the communities table
      // In a more sophisticated implementation, we would store individual ratings
      // in a separate table and calculate the average

      // For now, we'll just update the rating field directly
      await _supabase
          .from('communities')
          .update({'rating': rating}).eq('id', communityId);

      // Show success notification
      final notificationService = NotificationService();
      await notificationService.showNotification(
        id: communityId.hashCode + 1, // Different ID from other notifications
        title: 'Rating Submitted',
        body: 'Thanks for rating ${community['name']}!',
        payload: 'community_${communityId}_rating',
      );

      // Update the community in joined communities list if it exists there
      final index =
          _joinedCommunities.indexWhere((c) => c['id'] == communityId);
      if (index != -1) {
        _joinedCommunities[index]['rating'] = rating;
      }
    } catch (e) {
      debugPrint('Error rating community: $e');
      rethrow;
    }
  }

  // Remove _saveToStorage() method completely

  // Replace loadFromStorage() with a method that loads data from Supabase
  Future<void> loadUserCommunities() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        debugPrint('Cannot load communities: User not authenticated');
        return;
      }

      debugPrint('Loading communities for user: $userId');

      // Clear the current list
      _joinedCommunities.clear();

      // Load all communities the user is a member of
      final response = await _supabase
          .from('community_members')
          .select('community_id, role, communities:community_id(*)')
          .eq('user_id', userId);

      if (response.isEmpty) {
        debugPrint('No communities found for user $userId');
        return;
      }

      for (var item in response) {
        if (item['communities'] != null) {
          // Extract the community data and include the user's role
          Map<String, dynamic> community = item['communities'];
          community['role'] =
              item['role']; // Add user's role to the community object
          _joinedCommunities.add(community);
        }
      }

      debugPrint(
          'Loaded ${_joinedCommunities.length} joined communities for user $userId');
    } catch (e) {
      debugPrint('Error loading user communities: $e');
    }
  }

  // Get featured communities based on complex ranking (location 40%, rating 30%, activity 30%)
  Future<List<Map<String, dynamic>>> getFeaturedCommunities(
      {double? userLat, double? userLng, int limit = 3}) async {
    try {
      // First get all communities
      final response = await _supabase.from('communities').select();

      List<Map<String, dynamic>> communities =
          List<Map<String, dynamic>>.from(response);

      // Calculate a score for each community
      for (var community in communities) {
        double locationScore = 0;
        double ratingScore = 0;
        double activityScore = 0;

        // Calculate location score (40%) - higher score for closer communities
        if (userLat != null &&
            userLng != null &&
            community['latitude'] != null &&
            community['longitude'] != null) {
          // Calculate distance between user and community
          final communityLat = (community['latitude'] as num).toDouble();
          final communityLng = (community['longitude'] as num).toDouble();

          final distance =
              calculateDistance(userLat, userLng, communityLat, communityLng);

          // Inverse relationship - closer = higher score (max 10 miles consideration)
          locationScore = distance <= 10 ? (10 - distance) / 10 * 40 : 0;
        }

        // Calculate rating score (30%) - higher rating = higher score
        if (community['rating'] != null) {
          final rating = (community['rating'] as num).toDouble();
          // Scale from 0-5 to 0-30
          ratingScore = (rating / 5) * 30;
        }

        // Calculate activity score (30%) - based on members and recency
        if (community['members'] != null) {
          // Member count factor (up to 100 members considered active)
          final memberFactor = min(community['members'] as num, 100) / 100;

          // Recency factor - more recent communities get higher scores
          double recencyFactor = 1.0; // Default
          if (community['created_at'] != null) {
            final createdAt =
                DateTime.parse(community['created_at'].toString());
            final now = DateTime.now();
            final daysSinceCreation = now.difference(createdAt).inDays;

            // Communities created in the last 30 days get higher scores
            recencyFactor =
                daysSinceCreation <= 30 ? (30 - daysSinceCreation) / 30 : 0.3;
          }

          // Update frequency (to be implemented if there's an 'updated_at' field)
          // For now, using a static factor
          const updateFactor = 0.8;

          // Combined activity score
          activityScore =
              (memberFactor * 0.5 + recencyFactor * 0.3 + updateFactor * 0.2) *
                  30;
        }

        // Calculate total score
        community['feature_score'] =
            locationScore + ratingScore + activityScore;
      }

      // Sort communities by total score (descending)
      communities.sort((a, b) =>
          (b['feature_score'] ?? 0).compareTo(a['feature_score'] ?? 0));

      // Return the top communities, limited by the parameter
      return communities.take(limit).toList();
    } catch (e) {
      debugPrint('Error fetching featured communities: $e');
      return [];
    }
  }

  // Make the distance calculation method public
  double calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    const p = 0.017453292519943295; // Math.PI / 180
    final a = 0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lng2 - lng1) * p)) / 2;

    // Return distance in miles (2 * R * asin(sqrt(a)) where R = 3956 miles)
    return 7912 * asin(sqrt(a)); // 2 * 3956 = 7912
  }

  // Helper method to calculate distance between two coordinates in miles
  double _calculateDistance(
      double lat1, double lng1, double lat2, double lng2) {
    return calculateDistance(lat1, lng1, lat2, lng2);
  }

  // Verify if user is authenticated and get ID
  Future<String> _authenticatedUserId() async {
    final String? userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('User not authenticated');
    }
    return userId;
  }
}
