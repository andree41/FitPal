# Sport Community Finder

A Flutter application to connect sports enthusiasts, discover communities, join events, and engage with fellow athletes.

## Features

- **User Authentication**: Secure login/signup using Supabase Auth
- **Community Discovery**: Explore sports communities based on interests and location
- **Event Management**: Create, join, and track sports events
- **Social Feed**: Share updates, photos, and interact with community posts
- **Profile Management**: Customize user profiles with sports preferences and achievements
- **Real-time Notifications**: Stay updated on event invitations, community activities, and messages
- **Dark/Light Theme**: Toggle between light and dark modes for better user experience
- **Chat Functionality**: Direct messaging with community members and event participants

## Dependencies & APIs

### Core Packages
- **Flutter SDK**: UI framework for building cross-platform applications
- **Dart**: Programming language used for Flutter development

### External Libraries
- **supabase_flutter**: Backend-as-a-Service integration for authentication, database, and storage
- **theme_provider**: Theme management for light/dark mode functionality
- **flutter_local_notifications**: Local notification system for event reminders and updates
- **geolocator**: Location services for event location detection and distance calculations
- **permission_handler**: Permission management for accessing device features (location, notifications)
- **url_launcher**: URL handling for opening external links and maps
- **cached_network_image**: Efficient image caching and loading for event/community images

### Backend Services
- **Supabase**: 
  - Authentication: User registration and login
  - Database: Event, community, and user data storage
  - Real-time subscriptions: Live updates for events and messages
  - Storage: Image hosting for profiles, events, and communities

### API Endpoints
- Supabase REST API: For database operations (events, communities, user data)
- Supabase Realtime API: For live updates and notifications
- Geolocation API: For location-based event filtering

### dependencies
  flutter:
    sdk: flutter
  theme_provider: ^0.6.0
  supabase_flutter: ^1.10.0
  flutter_local_notifications: ^15.1.1
  geolocator: ^10.1.0
  permission_handler: ^10.2.0
  url_launcher: ^6.2.3
  cached_network_image: ^3.2.3
  shared_preferences: ^2.2.2
  intl: ^0.18.1
  equatable: ^2.0.5
  flutter_bloc: ^8.1.3
