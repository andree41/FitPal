import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class EventModel {
  final String? id;
  final String name;
  final String sport;
  final String gameFormat;
  final String description;
  final String location;
  final DateTime date;
  final TimeOfDay time;
  final int capacity;
  final String activityAccess;
  final String skillLevel;
  final String activityType;
  final bool isPaid;
  final String price;
  final String? communityName;
  final String? createdBy;
  final String? imageUrl;

  // Add these new properties for location coordinates
  final double? latitude;
  final double? longitude;
  final DateTime? locationDetectedAt;

  EventModel({
    this.id,
    required this.name,
    required this.sport,
    required this.gameFormat,
    required this.description,
    required this.location,
    required this.date,
    required this.time,
    required this.capacity,
    required this.activityAccess,
    required this.skillLevel,
    required this.activityType,
    required this.isPaid,
    required this.price,
    this.communityName,
    this.createdBy,
    this.imageUrl,
    // Add the new parameters with default values to avoid breaking existing code
    this.latitude,
    this.longitude,
    this.locationDetectedAt,
  });

  // Factory method to create an EventModel from JSON data
  factory EventModel.fromJson(Map<String, dynamic> json) {
    // Parse the date from ISO string format
    final date = DateTime.parse(json['date']);

    // Set the time using the hours and minutes from the date field
    final time = TimeOfDay(hour: date.hour, minute: date.minute);

    // Extract just the date part for the date field
    final eventDate = DateTime(date.year, date.month, date.day);

    // Handle potentially missing fields with defaults
    return EventModel(
      id: json['id']?.toString(),
      name: json['name'] ?? '',
      sport: json['category'] ?? '',
      gameFormat: json['game_format'] ?? 'Regular',
      description: json['description'] ?? '',
      location: json['location'] ?? '',
      date: eventDate,
      time: time,
      capacity: json['capacity'] ?? 10,
      activityAccess: json['activity_access'] ?? 'Public',
      skillLevel: json['skill_level'] ?? 'All Levels',
      activityType: json['activity_type'] ?? 'Regular',
      isPaid: !(json['is_free'] ?? true),
      price: json['price']?.toString() ?? '0',
      communityName: json['community_name'],
      createdBy: json['created_by'],
      imageUrl: json['image'] ?? json['image_url'],
      // Add the new fields with proper parsing
      latitude: json['latitude'] != null
          ? double.tryParse(json['latitude'].toString())
          : null,
      longitude: json['longitude'] != null
          ? double.tryParse(json['longitude'].toString())
          : null,
      locationDetectedAt: json['location_detected_at'] != null
          ? DateTime.parse(json['location_detected_at'])
          : null,
    );
  }

  // Convert an EventModel to JSON format
  Map<String, dynamic> toJson() {
    final dateTime = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    return {
      'name': name,
      'category': sport,
      'game_format': gameFormat,
      'description': description,
      'location': location,
      'date': dateTime.toIso8601String(),
      'capacity': capacity,
      'is_free': !isPaid,
      'price': isPaid ? price : null,
      'activity_access': activityAccess,
      'skill_level': skillLevel,
      'activity_type': activityType,
      'community_name': communityName,
      'image': imageUrl,
      // Add the new fields to the JSON output
      'latitude': latitude,
      'longitude': longitude,
      'location_detected_at': locationDetectedAt?.toIso8601String(),
    };
  }

  // Create a copy of this EventModel with specified fields updated
  EventModel copyWith({
    String? id,
    String? name,
    String? sport,
    String? gameFormat,
    String? description,
    String? location,
    DateTime? date,
    TimeOfDay? time,
    int? capacity,
    String? activityAccess,
    String? skillLevel,
    String? activityType,
    bool? isPaid,
    String? price,
    String? communityName,
    String? createdBy,
    String? imageUrl,
    // Add the new fields to copyWith
    double? latitude,
    double? longitude,
    DateTime? locationDetectedAt,
  }) {
    return EventModel(
      id: id ?? this.id,
      name: name ?? this.name,
      sport: sport ?? this.sport,
      gameFormat: gameFormat ?? this.gameFormat,
      description: description ?? this.description,
      location: location ?? this.location,
      date: date ?? this.date,
      time: time ?? this.time,
      capacity: capacity ?? this.capacity,
      activityAccess: activityAccess ?? this.activityAccess,
      skillLevel: skillLevel ?? this.skillLevel,
      activityType: activityType ?? this.activityType,
      isPaid: isPaid ?? this.isPaid,
      price: price ?? this.price,
      communityName: communityName ?? this.communityName,
      createdBy: createdBy ?? this.createdBy,
      imageUrl: imageUrl ?? this.imageUrl,
      // Include the new fields in the copied model
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationDetectedAt: locationDetectedAt ?? this.locationDetectedAt,
    );
  }

  @override
  String toString() {
    return 'EventModel{id: $id, name: $name, sport: $sport, ...}';
  }
}
