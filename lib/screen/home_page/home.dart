// lib/screen/home.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sport_community_finder/screen/explore_page/community/community_detail.dart';
import 'package:sport_community_finder/screen/explore_page/community/create_community.dart';
import 'package:sport_community_finder/screen/explore_page/community/explore_community.dart';
import 'package:sport_community_finder/screen/explore_page/event/create_event.dart';
import 'package:sport_community_finder/screen/explore_page/event/event_detail.dart';
import 'package:sport_community_finder/screen/explore_page/explore.dart';
import 'package:sport_community_finder/screen/home_page/category.dart';
import 'package:sport_community_finder/screen/home_page/chat_page/chat_list.dart';
import 'package:sport_community_finder/services/rsvp_service.dart';
import 'package:sport_community_finder/services/event_service.dart';
import 'package:sport_community_finder/services/community_service.dart';
import 'package:location/location.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sport_community_finder/services/navigation_service.dart';

// Initialize Supabase client
final supabase = Supabase.instance.client;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

// Add these state variables to your _HomeScreenState class
class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> featuredCommunities = [];
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> nearbyEvents = [];
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  List<Map<String, dynamic>> _searchResults = [];

  // Add this method for handling search
  Future<void> _performSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    try {
      // Search communities
      final communityResponse = await supabase
          .from('communities')
          .select()
          .ilike('name', '%$query%')
          .limit(5);

      // Search events
      final eventResponse = await supabase
          .from('events')
          .select()
          .ilike('name', '%$query%')
          .limit(5);

      setState(() {
        _searchResults = [
          ...List<Map<String, dynamic>>.from(communityResponse),
          ...List<Map<String, dynamic>>.from(eventResponse)
        ];
      });
    } catch (e) {
      debugPrint('Search error: $e');
      setState(() {
        _searchResults = [];
      });
    }
  }

  final Location _location = Location();
  LocationData? _currentLocation;
  bool _isLoadingLocation = true;
  String _locationErrorMessage = '';
  String _currentAddress = 'Loading location...';

  @override
  void initState() {
    super.initState();
    debugPrint('HomeScreen initState called');
    _initLocationService();
    // Add slight delay to ensure widget is mounted
    Future.delayed(Duration.zero, () {
      if (mounted) {
        fetchCommunities();
        fetchCategories();
        fetchNearbyEvents();
      }
    });
  }

  Future<void> _initLocationService() async {
    bool serviceEnabled;
    PermissionStatus permissionGranted;

    try {
      // Check if location services are enabled
      serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location.requestService();
        if (!serviceEnabled) {
          setState(() {
            _locationErrorMessage = 'Location services are disabled';
            _isLoadingLocation = false;
            _currentAddress = 'Location unavailable';
          });
          return;
        }
      }

      // Check if permission is granted
      permissionGranted = await _location.hasPermission();
      if (permissionGranted == PermissionStatus.denied) {
        permissionGranted = await _location.requestPermission();
        if (permissionGranted != PermissionStatus.granted) {
          setState(() {
            _locationErrorMessage = 'Location permission denied';
            _isLoadingLocation = false;
            _currentAddress = 'Location unavailable';
          });
          return;
        }
      }

      // Get the current location
      _currentLocation = await _location.getLocation();

      // For simplicity, we'll just display coordinates
      // In a real app, you would use reverse geocoding to get the actual address
      setState(() {
        _isLoadingLocation = false;
        _currentAddress = _currentLocation != null
            ? '${_currentLocation!.latitude?.toStringAsFixed(2)}, ${_currentLocation!.longitude?.toStringAsFixed(2)}'
            : 'Unknown location';
      });

      // Listen for location changes
      _location.onLocationChanged.listen((LocationData currentLocation) {
        setState(() {
          _currentLocation = currentLocation;
          _currentAddress =
              '${currentLocation.latitude?.toStringAsFixed(2)}, ${currentLocation.longitude?.toStringAsFixed(2)}';
        });
      });
    } catch (e) {
      setState(() {
        _locationErrorMessage = 'Error getting location: $e';
        _isLoadingLocation = false;
        _currentAddress = 'Location error';
      });
    }
  }

  Future<void> fetchCommunities() async {
    try {
      debugPrint('Fetching featured communities...');

      // Initialize the community service
      final CommunityService communityService = CommunityService();

      // Use our new method to get featured communities based on ranking algorithm
      // Pass the user's location if available
      final communities = await communityService.getFeaturedCommunities(
          userLat: _currentLocation?.latitude,
          userLng: _currentLocation?.longitude,
          limit: 3 // Show only top 3 featured communities
          );

      debugPrint('Featured communities fetched: ${communities.length}');

      // For each community, add distance info if location is available
      if (_currentLocation != null) {
        for (var community in communities) {
          if (community['latitude'] != null && community['longitude'] != null) {
            // Calculate distance between user and community
            final lat = (community['latitude'] as num).toDouble();
            final lng = (community['longitude'] as num).toDouble();

            community['distance'] = communityService.calculateDistance(
                _currentLocation!.latitude!,
                _currentLocation!.longitude!,
                lat,
                lng);
          } else {
            community['distance'] = null;
          }
        }
      }

      setState(() {
        featuredCommunities = communities;
      });
    } catch (error) {
      debugPrint('Error fetching featured communities: $error');
      setState(() {
        featuredCommunities = []; // Empty list on error
      });
    }
  }

  Future<void> fetchCategories() async {
    try {
      debugPrint('Fetching categories from Supabase...');

      final response = await supabase.from('categories').select().order('name');

      debugPrint('Categories response: ${response.toString()}');
      debugPrint('Categories response length: ${response?.length ?? 0}');

      // Proper type casting
      final List<Map<String, dynamic>> typedResponse =
          List<Map<String, dynamic>>.from(
              response.map((item) => Map<String, dynamic>.from(item)));

      if (typedResponse.isNotEmpty) {
        final List<Map<String, dynamic>> formattedCategories =
            typedResponse.map<Map<String, dynamic>>((category) {
          // Convert string icon to actual Flutter icon
          IconData iconData = Icons.sports; // Default icon

          // Map icon names to actual Flutter icons
          switch (category['icon']) {
            // Changed from icon_name to icon
            case 'basketball':
              iconData = Icons.sports_basketball;
              break;
            case 'soccer':
              iconData = Icons.sports_soccer;
              break;
            case 'tennis':
              iconData = Icons.sports_tennis;
              break;
            case 'running':
              iconData = Icons.directions_run;
              break;
            case 'cycling':
              iconData = Icons.directions_bike;
              break;
            case 'swimming':
              iconData = Icons.pool;
              break;
            case 'yoga':
              iconData = Icons.self_improvement;
              break;
            default:
              iconData = Icons.sports;
          }

          return {
            'id': category['id'],
            'name': category['name'] ?? 'Unknown',
            'icon': iconData,
          };
        }).toList();

        // Add "More" option at the end only if we have categories from Supabase
        formattedCategories.add({
          'name': 'More',
          'icon': Icons.more_horiz,
        });

        setState(() {
          categories = formattedCategories;
        });
      } else {
        // Set empty array - no fallback
        setState(() {
          categories = [];
        });
      }
    } catch (error) {
      debugPrint('Error fetching categories: $error');
      setState(() {
        categories = []; // Empty list, no fallback
      });
    }
  }

  Future<void> fetchNearbyEvents() async {
    try {
      debugPrint('Fetching nearby events from Supabase...');

      // Check if we have user location
      if (_currentLocation == null) {
        // If no location, just fetch upcoming events without distance filtering
        final response = await supabase
            .from('events')
            .select()
            .gt('date', DateTime.now().toIso8601String())
            .order('date')
            .limit(5);

        debugPrint('Events response (no location): ${response.toString()}');
        _processEventsResponse(response);
        return;
      }

      // If we have location, use the EventService to get events with distance
      final eventService = EventService();
      final events = await eventService.getEvents(
        showOnlyUpcoming: true,
        userLat: _currentLocation!.latitude,
        userLng: _currentLocation!.longitude,
      );

      // Sort by distance and take the closest 3
      events.sort((a, b) {
        final distanceA = a['distance'] ?? double.infinity;
        final distanceB = b['distance'] ?? double.infinity;
        return distanceA.compareTo(distanceB);
      });

      // Take only the 3 closest events
      final closestEvents = events.take(3).toList();

      debugPrint('Nearby events found: ${closestEvents.length}');

      // Format events for display
      final formattedEvents = closestEvents.map((event) {
        return {
          'id': event['id'],
          'name': event['name'],
          'location': event['location'],
          'date': event['date'],
          'image': event['image'] ?? 'https://via.placeholder.com/150',
          'description': event['description'],
          'distance': event['distance'], // Include distance information
        };
      }).toList();

      setState(() {
        nearbyEvents = formattedEvents;
      });
    } catch (error) {
      debugPrint('Error fetching events: $error');
      setState(() {
        nearbyEvents = [];
      });
    }
  }

  // Helper method to process events response when no location is available
  void _processEventsResponse(dynamic response) {
    final List<Map<String, dynamic>> typedResponse =
        List<Map<String, dynamic>>.from(
            response.map((item) => Map<String, dynamic>.from(item)));

    final formattedEvents = typedResponse.map((event) {
      return {
        'id': event['id'],
        'name': event['name'],
        'location': event['location'],
        'date': event['date'],
        'image': event['image'] ?? 'https://via.placeholder.com/150',
        'description': event['description'],
      };
    }).toList();

    setState(() {
      nearbyEvents = formattedEvents;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              pinned: false,
              snap: true,
              elevation: 0,
              backgroundColor: Colors.transparent,
              title: Row(
                children: [
                  Icon(
                    Icons.location_on,
                    color: Theme.of(context).colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 4),
                  _isLoadingLocation
                      ? Row(
                          children: [
                            SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text('Getting location...',
                                style: TextStyle(fontSize: 14)),
                          ],
                        )
                      : Expanded(
                          child: Text(
                            _currentAddress,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                  _isLoadingLocation
                      ? Container()
                      : const Icon(Icons.arrow_drop_down),
                ],
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.event_note),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const UserRsvpScreen(),
                      ),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.message_outlined),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => ChatListScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      'Find your sport community',
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                    ),
                    const SizedBox(height: 20),

                    // Search bar
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          const Icon(Icons.search),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              decoration: const InputDecoration(
                                hintText: 'Search communities or sports',
                                border: InputBorder.none,
                                contentPadding:
                                    EdgeInsets.symmetric(vertical: 16),
                              ),
                              onSubmitted: (value) => _performSearch(value),
                            ),
                          ),
                          _isSearching
                              ? IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {
                                      _isSearching = false;
                                      _searchResults = [];
                                    });
                                  },
                                )
                              : const Icon(Icons.filter_list),
                        ],
                      ),
                    ),

                    // Display search results when searching
                    if (_isSearching) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Search Results',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 16),
                      _searchResults.isEmpty
                          ? Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.search_off,
                                    size: 48,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No results found',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Try different keywords',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _searchResults.length,
                              itemBuilder: (context, index) {
                                final result = _searchResults[index];
                                final isCommunity =
                                    result.containsKey('members');

                                return ListTile(
                                  leading: Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      image: result['image'] != null
                                          ? DecorationImage(
                                              image:
                                                  NetworkImage(result['image']),
                                              fit: BoxFit.cover,
                                            )
                                          : null,
                                      color: result['image'] == null
                                          ? Theme.of(context)
                                              .colorScheme
                                              .primaryContainer
                                          : null,
                                    ),
                                    child: result['image'] == null
                                        ? Icon(
                                            isCommunity
                                                ? Icons.group
                                                : Icons.event,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                          )
                                        : null,
                                  ),
                                  title: Text(result['name'] ?? 'Unnamed'),
                                  subtitle: Text(isCommunity
                                      ? '${result['category'] ?? 'Community'} • ${result['location'] ?? 'No location'}'
                                      : 'Event • ${result['location'] ?? 'No location'}'),
                                  onTap: () {
                                    if (isCommunity) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              CommunityDetailScreen(
                                                  community: result),
                                        ),
                                      );
                                    } else {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              EventDetailScreen(event: result),
                                        ),
                                      );
                                    }
                                  },
                                );
                              },
                            ),
                      const Divider(height: 32),
                    ],

                    const SizedBox(height: 24),

                    // Categories section
                    Text(
                      'Categories',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // Categories horizontal list
            SliverToBoxAdapter(
              child: SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    return GestureDetector(
                      onTap: () {
                        if (category['name'] == 'More') {
                          // Navigate to the category selection screen
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const CategorySelectionScreen(),
                            ),
                          );
                        } else {
                          // Navigate directly to explore with this category
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ExploreScreen(
                                initialFilter: category['name'],
                                selectedCategories: [category['name']],
                              ),
                            ),
                          );
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: Column(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(
                                category['icon'],
                                color: Theme.of(context).colorScheme.primary,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              category['name'],
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => CreateCommunityScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.group_add),
                            label: const Text('Create Community'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              foregroundColor:
                                  Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const CreateEventScreen(),
                                ),
                              );
                              // Navigate to create event page
                            },
                            icon: const Icon(Icons.event_available),
                            label: const Text('Create Event'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              foregroundColor:
                                  Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Featured Communities',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const ExploreCommunityScreen(),
                                fullscreenDialog: false,
                              ),
                            );
                          },
                          child: const Text('See All'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Featured communities
            SliverToBoxAdapter(
              child: SizedBox(
                height: 240,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: featuredCommunities.length,
                  itemBuilder: (context, index) {
                    final community = featuredCommunities[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CommunityDetailScreen(
                              community: {
                                ...community,
                                'id': 'community_${index + 1}',
                                'description':
                                    'This is a vibrant community for ${community['category']} enthusiasts of all levels. We meet regularly for practice, games, and social events. Join us to improve your skills and make new friends!',
                                'rating': (3.5 + index * 0.5).clamp(3.5, 5.0),
                                'distance': (index + 1) * 0.8,
                              },
                            ),
                          ),
                        );
                      },
                      child: Container(
                        width: 280,
                        margin: const EdgeInsets.only(right: 16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            // Background image with gradient overlay
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                decoration: BoxDecoration(
                                  image: DecorationImage(
                                    image: NetworkImage(community['image']),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Colors.black.withOpacity(0.7),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // Content
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primaryContainer
                                            .withOpacity(0.9),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        community['category'],
                                        style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      community['name'],
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.location_on,
                                          color: Colors.white70,
                                          size: 14,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          community['location'],
                                          style: const TextStyle(
                                            color: Colors.white70,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.people,
                                          color: Colors.white70,
                                          size: 14,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${community['members']} members',
                                          style: const TextStyle(
                                            color: Colors.white70,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Nearby events section
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Nearby Events',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => ExploreScreen(
                                  initialFilter: 'All',
                                  isEventView: true,
                                  showNearbyOnly: true,
                                  maxDistance: 5.0,
                                ),
                              ),
                            );
                          },
                          child: const Text('See All'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Nearby events list with empty state handling
                    nearbyEvents.isEmpty
                        ? Container(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            alignment: Alignment.center,
                            child: Column(
                              children: [
                                Icon(
                                  Icons.event_busy,
                                  size: 64,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No nearby events found',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Create one or explore more',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const CreateEventScreen(),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.add),
                                      label: const Text('Create Event'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (context) => ExploreScreen(
                                              initialFilter: 'All',
                                              isEventView: true,
                                            ),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.explore),
                                      label: const Text('Explore More'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )
                        : Column(
                            children: nearbyEvents
                                .map((event) => Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 16),
                                      child: GestureDetector(
                                        onTap: () {
                                          final index =
                                              nearbyEvents.indexOf(event);
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  EventDetailScreen(
                                                event: {
                                                  ...event,
                                                  'id': event['id'] ??
                                                      'event_${index + 1}',
                                                  'date': event['date'] ??
                                                      DateTime.now()
                                                          .add(Duration(
                                                              days: index + 2))
                                                          .toIso8601String(),
                                                  'category': index == 0
                                                      ? 'Basketball'
                                                      : 'Yoga',
                                                  'description': event[
                                                          'description'] ??
                                                      'Join us for this exciting ${index == 0 ? "Basketball Tournament" : "Yoga Session"} where all skill levels are welcome. Equipment will be provided, just bring yourself and your energy!',
                                                  'attendees':
                                                      index == 0 ? 18 : 12,
                                                  'capacity':
                                                      index == 0 ? 24 : 20,
                                                  'organizer': index == 0
                                                      ? 'Downtown Basketball Club'
                                                      : 'Morning Yoga Club',
                                                  'isFree':
                                                      index == 0 ? false : true,
                                                  'price': index == 0
                                                      ? '\$5'
                                                      : 'Free',
                                                },
                                              ),
                                            ),
                                          );
                                        },
                                        child: Card(
                                          elevation: 3,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              // Event image
                                              ClipRRect(
                                                borderRadius:
                                                    const BorderRadius.only(
                                                  topLeft: Radius.circular(12),
                                                  bottomLeft:
                                                      Radius.circular(12),
                                                ),
                                                child: Image.network(
                                                  event['image'] ??
                                                      'https://via.placeholder.com/150',
                                                  width: 100,
                                                  height: 100,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                      Container(
                                                    width: 100,
                                                    height: 100,
                                                    color: Colors.grey[300],
                                                    child: const Icon(
                                                        Icons.event,
                                                        size: 40),
                                                  ),
                                                ),
                                              ),
                                              // Event details
                                              Expanded(
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.all(12),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        event['name'] ??
                                                            'Event',
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 16,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Row(
                                                        children: [
                                                          const Icon(
                                                              Icons.location_on,
                                                              size: 14,
                                                              color:
                                                                  Colors.grey),
                                                          const SizedBox(
                                                              width: 4),
                                                          Expanded(
                                                            child: Text(
                                                              event['location'] ??
                                                                  'Unknown location',
                                                              style: TextStyle(
                                                                  color: Colors
                                                                          .grey[
                                                                      700],
                                                                  fontSize: 12),
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Row(
                                                        children: [
                                                          const Icon(
                                                              Icons
                                                                  .calendar_today,
                                                              size: 14,
                                                              color:
                                                                  Colors.grey),
                                                          const SizedBox(
                                                              width: 4),
                                                          Text(
                                                            event['date'] !=
                                                                    null
                                                                ? DateFormat(
                                                                        'MMM d, y - h:mm a')
                                                                    .format(DateTime.parse(
                                                                            event['date'])
                                                                        .toLocal())
                                                                : 'Date not set',
                                                            style: TextStyle(
                                                                color: Colors
                                                                    .grey[700],
                                                                fontSize: 12),
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 8),
                                                      // Display distance if available
                                                      if (event['distance'] !=
                                                          null)
                                                        Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal: 8,
                                                                  vertical: 2),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: Colors.green
                                                                .withOpacity(
                                                                    0.2),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        12),
                                                          ),
                                                          child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              const Icon(
                                                                  Icons.near_me,
                                                                  size: 12,
                                                                  color: Colors
                                                                      .green),
                                                              const SizedBox(
                                                                  width: 4),
                                                              Text(
                                                                '${event['distance']} miles away',
                                                                style:
                                                                    const TextStyle(
                                                                  color: Colors
                                                                      .green,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontSize: 12,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ))
                                .toList(),
                          ),
                  ],
                ),
              ),
            ),

            // Add some bottom padding
            const SliverToBoxAdapter(
              child: SizedBox(height: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class UserRsvpScreen extends StatefulWidget {
  const UserRsvpScreen({super.key});

  @override
  State<UserRsvpScreen> createState() => _UserRsvpScreenState();
}

class _UserRsvpScreenState extends State<UserRsvpScreen> {
  final RsvpService _rsvpService = RsvpService();
  List<Map<String, dynamic>> userRsvps = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchUserRsvps();
  }

  Future<void> fetchUserRsvps() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    try {
      final rsvps = await _rsvpService.getUserRsvps();
      setState(() {
        userRsvps = rsvps;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = "Failed to load RSVPs";
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your RSVPs')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(child: Text(errorMessage!))
              : userRsvps.isEmpty
                  ? const Center(child: Text('No RSVPs found'))
                  : RefreshIndicator(
                      onRefresh: fetchUserRsvps,
                      child: ListView.builder(
                        itemCount: userRsvps.length,
                        itemBuilder: (context, index) {
                          final rsvp = userRsvps[index];
                          final event = rsvp['events'] as Map<String, dynamic>?;
                          final profile =
                              rsvp['profiles'] as Map<String, dynamic>?;

                          if (event == null) return const SizedBox.shrink();

                          return Card(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            child: ListTile(
                              leading: event['image'] != null
                                  ? Image.network(
                                      event['image'],
                                      width: 48,
                                      height: 48,
                                      fit: BoxFit.cover,
                                    )
                                  : const Icon(Icons.event),
                              title: Text(event['name'] ?? 'Event'),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    event['date'] != null
                                        ? DateFormat('MMM d, y - h:mm a')
                                            .format(
                                                DateTime.parse(event['date'])
                                                    .toLocal())
                                        : '',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                  Text(
                                    'Status: ${rsvp['status']}',
                                    style: TextStyle(
                                      color: _getStatusColor(rsvp['status']),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () async {
                                  final confirmed = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Delete RSVP'),
                                      content: const Text(
                                          'Are you sure you want to delete this RSVP?'),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, false),
                                          child: const Text('Cancel'),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, true),
                                          child: const Text('Delete'),
                                        ),
                                      ],
                                    ),
                                  );

                                  if (confirmed == true) {
                                    await _rsvpService.deleteRsvp(rsvp['id']);
                                    fetchUserRsvps();
                                  }
                                },
                              ),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => EventDetailScreen(
                                      event: event,
                                    ),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Going':
        return Colors.green;
      case 'Maybe':
        return Colors.orange;
      case 'Not Going':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
