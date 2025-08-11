import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileService {
  final supabase = Supabase.instance.client;

  // Get user profile data
  Future<Map<String, dynamic>> getUserProfile() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) {
        throw Exception('No authenticated user found');
      }

      // Try to fetch profile data
      try {
        final data =
            await supabase.from('profiles').select().eq('id', user.id).single();
        return data;
      } catch (e) {
        // If the profile doesn't exist, create one
        if (e.toString().contains('contains 0 rows')) {
          debugPrint('Profile not found, creating new profile');
          final newProfile = await _createInitialProfile(user);
          return newProfile;
        }
        rethrow;
      }
    } catch (e) {
      debugPrint('Error fetching user profile: $e');
      rethrow;
    }
  }

  // Create initial profile for a new user
  Future<Map<String, dynamic>> _createInitialProfile(User user) async {
    final initialProfileData = {
      'id': user.id,
      'full_name': user.userMetadata?['full_name'] ?? 'New User',
      'avatar_url': null,
      'email': user.email,
      'bio': '',
      'location': '',
      'role': 'Sports Enthusiast',
    };

    try {
      // Insert the initial profile
      final response =
          await supabase.from('profiles').insert(initialProfileData).select();

      if (response != null && response.isNotEmpty) {
        return response[0];
      } else {
        // If select returns empty but insert succeeded, return our initial data
        return initialProfileData;
      }
    } catch (e) {
      debugPrint('Error creating initial profile: $e');
      // If we can't create the profile, return a default map
      // so the app doesn't crash
      return {
        'id': user.id,
        'full_name': 'New User',
        'avatar_url': null,
        'email': user.email,
        'bio': '',
        'location': '',
        'role': 'Sports Enthusiast',
      };
    }
  }

  // Update user profile
  Future<void> updateProfile(Map<String, dynamic> userData) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('No authenticated user found');
      }

      // Create an update payload that matches the profiles table schema
      final updateData = <String, dynamic>{};

      // According to profiles table schema:
      if (userData['name'] != null) {
        updateData['full_name'] = userData['name'];
      }

      if (userData['bio'] != null) {
        updateData['bio'] = userData['bio'];
      }

      if (userData['location'] != null) {
        updateData['location'] = userData['location'];
      }

      if (userData['role'] != null) {
        updateData['role'] = userData['role'];
      }

      if (userData['image'] != null &&
          userData['image'].toString().isNotEmpty) {
        updateData['avatar_url'] = userData['image'];
      }

      if (userData['email'] != null &&
          userData['email'].toString().isNotEmpty) {
        updateData['email'] = userData['email'];
      }

      if (userData['phone'] != null &&
          userData['phone'].toString().isNotEmpty) {
        updateData['phone'] = userData['phone'];
      }

      // Debug info
      debugPrint('Updating profile with data: $updateData');

      // Check if profile exists first
      final checkProfile =
          await supabase.from('profiles').select('id').eq('id', userId);

      if (checkProfile.isEmpty) {
        // Profile doesn't exist, create it
        await _createInitialProfile(supabase.auth.currentUser!);
      }

      // Update profile in Supabase
      final response = await supabase
          .from('profiles')
          .update(updateData)
          .eq('id', userId)
          .select();

      debugPrint('Profile update response: $response');
    } catch (e) {
      debugPrint('Error updating profile: $e');
      rethrow;
    }
  }

  // Check if username is available (for unique constraint)
  Future<bool> isUsernameAvailable(String username) async {
    try {
      final response = await supabase
          .from('profiles')
          .select('id')
          .eq('username', username)
          .maybeSingle();

      return response == null; // If null, username is available
    } catch (e) {
      debugPrint('Error checking username: $e');
      return false;
    }
  }
}
