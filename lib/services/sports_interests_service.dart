import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';

class SportsInterestsService {
  final supabase = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> getUserSportsInterests() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final response = await supabase
          .from('sports_interests')
          .select()
          .eq('user_id', userId)
          .order('created_at');

      if (response == null) {
        return [];
      }

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching sports interests: $e');
      rethrow;
    }
  }

  Future<void> updateSportInterest(String id, Map<String, dynamic> data) async {
    try {
      await supabase.from('sports_interests').update({
        'is_selected': data['is_selected'],
        'skill_level': data['skill_level'],
        'representation': data['representation'],
        'description': data['description'],
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', id);
    } catch (e) {
      debugPrint('Error updating sport interest: $e');
      rethrow;
    }
  }

  Future<void> addSportInterest(Map<String, dynamic> data) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      await supabase.from('sports_interests').insert({
        'user_id': userId,
        'sport_name': data['sport_name'],
        'icon_name': data['icon_name'],
        'is_selected': data['is_selected'] ?? false,
        'skill_level': data['skill_level'],
        'representation': data['representation'],
        'description': data['description'],
      });
    } catch (e) {
      debugPrint('Error adding sport interest: $e');
      rethrow;
    }
  }
}
