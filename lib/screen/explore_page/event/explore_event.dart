import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sport_community_finder/screen/explore_page/event/event_detail.dart';
import 'package:sport_community_finder/screen/explore_page/event/create_event.dart';
import 'package:sport_community_finder/services/event_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';

class ExploreEventScreen extends StatefulWidget {
  final String? filterCategory;
  final bool? showNearbyOnly;
  final double? maxDistance;
  final String? sortBy;
  final bool? showOnlyUpcoming;
  final String? searchQuery;
  // New filter parameters
  final String? activityType;
  final String? gameFormat;
  final String? skillLevel;
  final double? minRating;
  final bool? showOnlyActive;

  const ExploreEventScreen({
    super.key,
    this.filterCategory,
    this.showNearbyOnly = false,
    this.maxDistance = 5.0,
    this.sortBy,
    this.showOnlyUpcoming = false,
    this.searchQuery,
    // Initialize new filter parameters
    this.activityType,
    this.gameFormat,
    this.skillLevel,
    this.minRating,
    this.showOnlyActive,
  });

  @override
  State<ExploreEventScreen> createState() => _ExploreEventScreenState();
}

class _ExploreEventScreenState extends State<ExploreEventScreen> {
  // State variables
  late String _sortBy;
  late bool _showOnlyUpcoming;
  late String? _searchQuery;

  // New filter state variables
  late String? _activityType;
  late String? _gameFormat;
  late String? _skillLevel;
  late double _minRating;
  late bool _showOnlyActive;

  // Add Supabase client
  final _supabase = Supabase.instance.client;

  // Add state variables for events and loading
  List<Map<String, dynamic>> _events = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Add EventService
  final _eventService = EventService();

  // Categories for event filtering
  final List<String> _categories = [
    'All',
    'Basketball',
    'Soccer',
    'Tennis',
    'Running',
    'Cycling',
    'Swimming',
    'Volleyball',
    'Yoga',
  ];

  // Activity types
  final List<String> _activityTypes = [
    'Any',
    'Competitive',
    'Casual',
    'Training',
  ];

  // Add sport-specific formats map, copied from create_event.dart
  final Map<String, List<String>> _sportFormats = {
    'Badminton': ['Singles', 'Doubles', 'Mixed Doubles'],
    'Basketball': ['Five-on-Five', 'Three-on-Three', 'One-on-One'],
    'Football': ['11-a-side', '7-a-side', '5-a-side'],
    'Volleyball': ['Indoor 6v6', 'Beach 2v2', 'Beach 4v4'],
    'Tennis': ['Singles', 'Doubles', 'Mixed Doubles'],
    'Table Tennis': ['Singles', 'Doubles'],
    'Swimming': ['Freestyle'],
    'Running': ['5K', '10K', 'Half Marathon', 'Marathon'],
    'Cycling': ['Road', 'Mountain', 'Track'],
    'Other': ['Custom']
  };

  // Game formats will now be dynamic
  List<String> _currentGameFormats = ['Any'];

  // Skill levels
  final List<String> _skillLevels = [
    'Any',
    'Beginner',
    'Intermediate',
    'Advanced',
    'Pro',
  ];

  // Sort options for events
  final List<String> _sortOptions = [
    'Date',
    'Distance',
    'Popular',
    'Rating', // Added rating sort option
  ];

  // Filter category state
  late String _selectedCategory;

  // Add location tracking variables
  bool _isGettingLocation = false;
  double? _currentUserLat;
  double? _currentUserLng;

  @override
  void initState() {
    super.initState();
    _sortBy = widget.sortBy ?? 'Date';
    _showOnlyUpcoming = widget.showOnlyUpcoming ?? true;
    _searchQuery = widget.searchQuery;
    // Always default to 'All' for the category to ensure events are fetched
    _selectedCategory = 'All'; // Changed to always default to 'All'

    // Initialize filter variables
    _activityType = widget.activityType;
    _gameFormat = widget.gameFormat;
    _skillLevel = widget.skillLevel;
    _minRating = widget.minRating ?? 0.0;
    _showOnlyActive = widget.showOnlyActive ?? false;

    _currentGameFormats = _getGameFormatsForSport(_selectedCategory);

    // Get user location but don't block initial load on it
    _getCurrentUserLocation();

    print(
        'Initializing ExploreEventScreen with filters: Category=$_selectedCategory, ShowOnlyUpcoming=$_showOnlyUpcoming');

    // Fetch events immediately
    _fetchEvents();
  }

  @override
  void didUpdateWidget(ExploreEventScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update when parent widget passes new values
    bool shouldRefetch = false;

    if (widget.sortBy != null && widget.sortBy != _sortBy) {
      setState(() {
        _sortBy = widget.sortBy!;
      });
      shouldRefetch = true;
    }
    if (widget.showOnlyUpcoming != null &&
        widget.showOnlyUpcoming != _showOnlyUpcoming) {
      setState(() {
        _showOnlyUpcoming = widget.showOnlyUpcoming!;
      });
      shouldRefetch = true;
    }
    if (widget.searchQuery != _searchQuery) {
      setState(() {
        _searchQuery = widget.searchQuery;
      });
      shouldRefetch = true;
    }

    // Refetch if any filter parameter changed
    if (oldWidget.filterCategory != widget.filterCategory ||
        oldWidget.showNearbyOnly != widget.showNearbyOnly ||
        oldWidget.maxDistance != widget.maxDistance ||
        oldWidget.activityType != widget.activityType ||
        oldWidget.gameFormat != widget.gameFormat ||
        oldWidget.skillLevel != widget.skillLevel ||
        oldWidget.minRating != widget.minRating ||
        oldWidget.showOnlyActive != widget.showOnlyActive) {
      shouldRefetch = true;
    }

    if (shouldRefetch) {
      _fetchEvents();
    }
  }

  // Method to get user's current location
  Future<void> _getCurrentUserLocation() async {
    setState(() {
      _isGettingLocation = true;
    });

    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // Location services are disabled
        print('Location services are disabled');
        return;
      }

      // Check for location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          // Permissions are denied
          print('Location permissions are denied');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        // Permissions are permanently denied
        print('Location permissions are permanently denied');
        return;
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 5),
      );

      setState(() {
        _currentUserLat = position.latitude;
        _currentUserLng = position.longitude;
        _isGettingLocation = false;
      });

      // Refetch events with the new location data
      _fetchEvents();
    } catch (e) {
      print('Error getting location: $e');
      setState(() {
        _isGettingLocation = false;
      });
    }
  }

  // Update this method to use current state for filtering
  Future<void> _fetchEvents() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      // Debug the category being used
      final categoryFilter =
          _selectedCategory == 'All' ? null : _selectedCategory;
      print(
          'Fetching events with category: ${categoryFilter ?? "All (null)"}, showOnlyUpcoming: $_showOnlyUpcoming');

      // Get events with basic filters and location data
      final events = await _eventService.getEvents(
        category: categoryFilter, // Pass null when 'All' is selected
        showOnlyUpcoming: _showOnlyUpcoming,
        searchQuery: _searchQuery,
        sortBy: _sortBy,
        userLat: _currentUserLat, // Pass user location
        userLng: _currentUserLng,
        maxDistance: widget.showNearbyOnly ?? false
            ? widget.maxDistance
            : null, // Only filter by distance if nearby is enabled
      );

      print('Fetched ${events.length} events from service');

      // Apply additional filters in memory based on current state
      List<Map<String, dynamic>> filteredEvents = events;

      // Apply distance filtering
      final bool showNearbyOnly = widget.showNearbyOnly ?? false;
      final double maxDistance = widget.maxDistance ?? 5.0;
      if (showNearbyOnly) {
        filteredEvents = filteredEvents
            .where((event) =>
                event['distance'] != null && event['distance'] <= maxDistance)
            .toList();
      }

      // Apply activity type filter
      if (_activityType != null) {
        filteredEvents = filteredEvents.where((event) {
          final activityType =
              event['activity_type'] ?? event['activitytype'] ?? '';
          return activityType.toString().toLowerCase() ==
              _activityType!.toLowerCase();
        }).toList();
      }

      // Apply game format filter
      if (_gameFormat != null) {
        filteredEvents = filteredEvents.where((event) {
          final gameFormat = event['game_format'] ?? event['gameformat'] ?? '';
          return gameFormat.toString().toLowerCase() ==
              _gameFormat!.toLowerCase();
        }).toList();
      }

      // Apply skill level filter
      if (_skillLevel != null) {
        filteredEvents = filteredEvents.where((event) {
          final skillLevel = event['skill_level'] ?? event['skilllevel'] ?? '';
          return skillLevel.toString().toLowerCase() ==
              _skillLevel!.toLowerCase();
        }).toList();
      }

      // Apply rating filter
      if (_minRating > 0) {
        filteredEvents = filteredEvents.where((event) {
          final rating = event['rating'] ?? 0.0;
          return (rating is num) ? rating >= _minRating : false;
        }).toList();
      }

      // Apply active organizer filter
      if (_showOnlyActive) {
        filteredEvents = filteredEvents.where((event) {
          final isActive = event['is_organizer_active'] ??
              event['isorganizeractive'] ??
              true;
          return isActive == true;
        }).toList();
      }

      setState(() {
        _events = filteredEvents;
        _isLoading = false;
        print('Updated state with ${_events.length} events');
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load events: ${e.toString()}';
        print('Error fetching events: $e');
      });
    }
  }

  // Filter and sort events
  List<Map<String, dynamic>> get filteredEvents {
    List<Map<String, dynamic>> result = List.from(_events);

    // Apply search filter if query exists
    if (_searchQuery != null && _searchQuery!.isNotEmpty) {
      final query = _searchQuery!.toLowerCase();
      result = result.where((event) {
        // Search in name, description, location, and category
        return event['name'].toString().toLowerCase().contains(query) ||
            (event['description'] != null &&
                event['description']
                    .toString()
                    .toLowerCase()
                    .contains(query)) ||
            event['location'].toString().toLowerCase().contains(query) ||
            event['category'].toString().toLowerCase().contains(query) ||
            (event['organizer'] != null &&
                event['organizer'].toString().toLowerCase().contains(query));
      }).toList();
    }

    // Apply sorting
    switch (_sortBy) {
      case 'Date':
        result.sort((a, b) {
          final aDate = a['date'] is String
              ? DateTime.parse(a['date'])
              : a['date'] as DateTime;
          final bDate = b['date'] is String
              ? DateTime.parse(b['date'])
              : b['date'] as DateTime;
          // Sort by newest first (descending order)
          return bDate.compareTo(aDate);
        });
        break;
      case 'Distance':
        result.sort((a, b) {
          final aDistance = a['distance'] ?? double.infinity;
          final bDistance = b['distance'] ?? double.infinity;
          return aDistance.compareTo(bDistance);
        });
        break;
      case 'Popular':
        result.sort((a, b) {
          final aPopular = a['ispopular'] == true;
          final bPopular = b['ispopular'] == true;
          if (aPopular == bPopular) {
            final aAttendees = a['attendees'] ?? 0;
            final bAttendees = b['attendees'] ?? 0;
            return bAttendees.compareTo(aAttendees);
          }
          return aPopular ? -1 : 1;
        });
        break;
      case 'Rating':
        result.sort((a, b) {
          final aRating = a['rating'] ?? 0.0;
          final bRating = b['rating'] ?? 0.0;
          return bRating.compareTo(aRating); // Higher ratings first
        });
        break;
    }

    return result;
  }

  // Add method to get game formats based on selected sport
  List<String> _getGameFormatsForSport(String category) {
    List<String> formats = ['Any']; // Always include 'Any' as first option

    // If a specific sport is selected, add its formats
    if (category != 'All' && _sportFormats.containsKey(category)) {
      formats.addAll(_sportFormats[category]!);
    } else {
      // If 'All' is selected or the category isn't in our map, add generic formats
      formats.addAll(['1v1', '2v2', '3v3', '5v5', 'Group']);
    }

    return formats;
  }

  // Show filter options bottom sheet
  void _showFilterBottomSheet(BuildContext context) {
    // Local state for the filter sheet
    String tempCategory = _selectedCategory;
    bool tempShowOnlyUpcoming = _showOnlyUpcoming;
    bool tempShowNearbyOnly = widget.showNearbyOnly ?? false;
    double tempMaxDistance = widget.maxDistance ?? 5.0;
    String? tempActivityType = _activityType;
    String? tempGameFormat = _gameFormat;
    String? tempSkillLevel = _skillLevel;
    double tempMinRating = _minRating;
    bool tempShowOnlyActive = _showOnlyActive;

    // Initialize game formats based on initial category
    List<String> tempGameFormats = _getGameFormatsForSport(tempCategory);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.9,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Filter Events',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          TextButton(
                            onPressed: () {
                              setModalState(() {
                                tempCategory = 'All';
                                tempShowOnlyUpcoming = false;
                                tempShowNearbyOnly = false;
                                tempMaxDistance = 5.0;
                                tempActivityType = null;
                                tempGameFormat = null;
                                tempSkillLevel = null;
                                tempMinRating = 0.0;
                                tempShowOnlyActive = false;
                              });
                            },
                            child: const Text('Reset'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Rest of the filter UI remains the same
                      // Category section
                      Text(
                        'Categories',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 16),

                      // Category chips - modify to update game formats when category changes
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: _categories.map((category) {
                          final isSelected = tempCategory == category;

                          return ChoiceChip(
                            label: Text(category),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) {
                                setModalState(() {
                                  tempCategory = category;
                                  // Update game formats when category changes
                                  tempGameFormats =
                                      _getGameFormatsForSport(category);
                                  // Reset game format selection
                                  tempGameFormat = null;
                                });
                              }
                            },
                            backgroundColor: Colors.grey[200],
                            selectedColor:
                                Theme.of(context).colorScheme.primary,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : Colors.black87,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 16),

                      // Distance section - add a refresh location button
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Show nearby only',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          Row(
                            children: [
                              if (_currentUserLat == null)
                                IconButton(
                                  icon: _isGettingLocation
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2))
                                      : const Icon(Icons.my_location),
                                  onPressed: _isGettingLocation
                                      ? null
                                      : () {
                                          setModalState(() {
                                            _getCurrentUserLocation();
                                          });
                                        },
                                  tooltip: 'Get current location',
                                ),
                              Switch(
                                value: tempShowNearbyOnly,
                                onChanged: (value) {
                                  setModalState(() {
                                    tempShowNearbyOnly = value;
                                    // If turning on nearby filter but no location yet, try to get it
                                    if (value &&
                                        _currentUserLat == null &&
                                        !_isGettingLocation) {
                                      _getCurrentUserLocation();
                                    }
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),

                      if (tempShowNearbyOnly) ...[
                        if (_currentUserLat == null) ...[
                          const Padding(
                            padding: EdgeInsets.only(top: 8.0),
                            child: Text(
                              'Location access is required for this filter',
                              style: TextStyle(
                                color: Colors.red,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                        Text(
                          'Maximum distance: ${tempMaxDistance.toStringAsFixed(1)} miles',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        const SizedBox(height: 8),
                        Slider(
                          value: tempMaxDistance,
                          min: 0.5,
                          max: 25.0, // Increased max distance
                          divisions: 49,
                          label: '${tempMaxDistance.toStringAsFixed(1)} mi',
                          onChanged: (value) {
                            setModalState(() {
                              tempMaxDistance = value;
                            });
                          },
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 16),
                      ],

                      // Activity Type Section
                      Text(
                        'Activity Type',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 16),

                      // Activity Type chips
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: _activityTypes.map((type) {
                          final isSelected = tempActivityType == type ||
                              (type == 'Any' && tempActivityType == null);

                          return ChoiceChip(
                            label: Text(type),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) {
                                setModalState(() {
                                  tempActivityType =
                                      type == 'Any' ? null : type;
                                });
                              }
                            },
                            backgroundColor: Colors.grey[200],
                            selectedColor:
                                Theme.of(context).colorScheme.primary,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : Colors.black87,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 16),

                      // Game Format Section - use dynamic tempGameFormats
                      Text(
                        'Game Format',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 16),

                      // Game Format chips - use dynamic tempGameFormats
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: tempGameFormats.map((format) {
                          final isSelected = tempGameFormat == format ||
                              (format == 'Any' && tempGameFormat == null);

                          return ChoiceChip(
                            label: Text(format),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) {
                                setModalState(() {
                                  tempGameFormat =
                                      format == 'Any' ? null : format;
                                });
                              }
                            },
                            backgroundColor: Colors.grey[200],
                            selectedColor:
                                Theme.of(context).colorScheme.primary,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : Colors.black87,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 16),

                      // Skill Level Section
                      Text(
                        'Skill Level',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 16),

                      // Skill Level chips
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: _skillLevels.map((level) {
                          final isSelected = tempSkillLevel == level ||
                              (level == 'Any' && tempSkillLevel == null);

                          return ChoiceChip(
                            label: Text(level),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) {
                                setModalState(() {
                                  tempSkillLevel =
                                      level == 'Any' ? null : level;
                                });
                              }
                            },
                            backgroundColor: Colors.grey[200],
                            selectedColor:
                                Theme.of(context).colorScheme.primary,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : Colors.black87,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 16),

                      // Rating Section
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Minimum Rating',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${tempMinRating.toStringAsFixed(1)}★',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                              Row(
                                children: List.generate(5, (index) {
                                  return Icon(
                                    index < tempMinRating
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: Colors.amber,
                                    size: 24,
                                  );
                                }),
                              ),
                            ],
                          ),
                          Slider(
                            value: tempMinRating,
                            min: 0.0,
                            max: 5.0,
                            divisions: 10,
                            label: '${tempMinRating.toStringAsFixed(1)}',
                            onChanged: (value) {
                              setModalState(() {
                                tempMinRating = value;
                              });
                            },
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 16),

                      // Active Users Only Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Active Organizers Only',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              Text(
                                'Show events from active organizers only',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          Switch(
                            value: tempShowOnlyActive,
                            onChanged: (value) {
                              setModalState(() {
                                tempShowOnlyActive = value;
                              });
                            },
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 16),

                      // Upcoming only option
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Show only upcoming events',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              Text(
                                'Hide past events',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          Switch(
                            value: tempShowOnlyUpcoming,
                            onChanged: (value) {
                              setModalState(() {
                                tempShowOnlyUpcoming = value;
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 16),

                      // Apply button - MODIFIED
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            // Close the filter dialog first
                            Navigator.pop(context);

                            // Apply filter changes directly to the current state
                            setState(() {
                              _selectedCategory = tempCategory;
                              _showOnlyUpcoming = tempShowOnlyUpcoming;
                              _activityType = tempActivityType;
                              _gameFormat = tempGameFormat;
                              _skillLevel = tempSkillLevel;
                              _minRating = tempMinRating;
                              _showOnlyActive = tempShowOnlyActive;

                              // Update current game formats for the selected category
                              _currentGameFormats =
                                  _getGameFormatsForSport(tempCategory);
                            });

                            // Add a filter indicator to show what's being applied
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Filters applied!'),
                                duration: Duration(seconds: 2),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );

                            // Refresh the events with new filters
                            _fetchEvents();
                          },
                          child: const Text(
                            'Apply Filters',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Show sort options bottom sheet
  void _showSortOptionsBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Sort Events',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              ..._sortOptions.map(
                (option) => ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  title: Text(option),
                  leading: Radio<String>(
                    value: option,
                    groupValue: _sortBy,
                    onChanged: (String? value) {
                      if (value != null) {
                        setState(() {
                          _sortBy = value;
                        });
                        Navigator.pop(context);
                        _fetchEvents();
                      }
                    },
                  ),
                  onTap: () {
                    setState(() {
                      _sortBy = option;
                    });
                    Navigator.pop(context);
                    _fetchEvents();
                  },
                ),
              ),
              if (_sortBy == 'Distance' && _currentUserLat == null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Location access is required for distance sorting',
                          style: TextStyle(
                            color: Colors.red[300],
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: _isGettingLocation
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.my_location),
                        onPressed:
                            _isGettingLocation ? null : _getCurrentUserLocation,
                        tooltip: 'Get current location',
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Filter and sort buttons row
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                // Filter button
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showFilterBottomSheet(context),
                    icon: const Icon(Icons.filter_list),
                    label: const Text('Filter'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Sort button
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showSortOptionsBottomSheet(context),
                    icon: const Icon(Icons.sort),
                    label: Text(_sortBy),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Main content
          Expanded(
            child: _isLoading
                ? _buildLoadingState()
                : _errorMessage != null
                    ? _buildErrorState()
                    : filteredEvents.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: filteredEvents.length,
                            itemBuilder: (context, index) {
                              final event = filteredEvents[index];
                              return _buildEventCard(event);
                            },
                          ),
          ),
        ],
      ),
      // Add FAB to create new event
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CreateEventScreen()),
          );

          if (result != null) {
            // Refresh the events list after creating a new event
            _fetchEvents();
          }
        },
        tooltip: 'Create New Event',
        child: const Icon(Icons.add),
      ),
    );
  }

  // Build loading state widget
  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  // Build empty state widget
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.event_busy, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text(
            'No events found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Text(
              _selectedCategory != 'All'
                  ? 'No $_selectedCategory events found. Try different filters or create a new event.'
                  : 'Try adjusting your filters or create a new event',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: () {
                  // Reset filters and try again
                  setState(() {
                    _selectedCategory = 'All';
                    _showOnlyUpcoming = true;
                    _activityType = null;
                    _gameFormat = null;
                    _skillLevel = null;
                    _minRating = 0.0;
                    _showOnlyActive = false;
                  });
                  _fetchEvents();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Reset Filters'),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const CreateEventScreen()),
                  );
                  if (result != null) {
                    _fetchEvents();
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Create Event'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Build error state widget
  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error, color: Colors.red, size: 48),
          const SizedBox(height: 16),
          Text(
            _errorMessage ?? 'An unknown error occurred.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: Colors.black54),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _fetchEvents,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // This method now needs to handle event updates and deletions
  Widget _buildEventCard(Map<String, dynamic> event) {
    // Parse the date with null safety
    final eventDate =
        event['date'] != null ? DateTime.parse(event['date']) : DateTime.now();
    final formattedDate = DateFormat('E, MMM d • h:mm a').format(eventDate);

    // Calculate attendance percentage with null safety
    final attendees = event['attendees'] ?? 0;
    final capacity = event['capacity'] ?? 1;
    final attendancePercentage = attendees / capacity;

    // Handle boolean fields
    final isPopular = event['is_popular'] ?? event['ispopular'] ?? false;
    final isFree = event['is_free'] ?? event['isfree'] ?? true;
    final price = event['price'] ?? (isFree ? 'Free' : 'Paid');

    // Make sure distance exists
    final distance =
        event['distance'] != null ? '${event['distance']} mi away' : '';

    return GestureDetector(
      onTap: () async {
        // Navigate to event detail screen when card is tapped with normalized data
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EventDetailScreen(
              event: _normalizeEventData(event),
            ),
          ),
        );

        // If returned with a result (edited or deleted), refresh events
        if (result != null && result['deleted'] == true) {
          _fetchEvents();
        }
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 16),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Event image
            Stack(
              children: [
                // Image
                SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: Image.network(
                    event['image'] ?? 'https://placeholder.com/150',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey[300],
                        child: const Center(child: Text('Image not available')),
                      );
                    },
                  ),
                ),

                // Category and price badges
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Category badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          event['category'] ?? 'Unknown',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      // Price badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isFree ? Colors.green : Colors.orange,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          price,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Popular badge
                if (isPopular == true) // Explicit comparison with true
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.local_fire_department,
                            color: Colors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'Popular',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

            // Event details
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Event name
                  Text(
                    event['name'],
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Date and time
                  Row(
                    children: [
                      Icon(Icons.calendar_today,
                          size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 8),
                      Text(
                        formattedDate,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Location and distance
                  Row(
                    children: [
                      Icon(Icons.location_on,
                          size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${event['location']} • $distance',
                          style: TextStyle(color: Colors.grey[600]),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Organizer
                  Row(
                    children: [
                      Icon(Icons.people, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 8),
                      Text(
                        'By ${event['organizer']}',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Attendance bar
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${event['attendees']}/${event['capacity']} attending',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${(attendancePercentage * 100).toInt()}% full',
                            style: TextStyle(
                              color: attendancePercentage > 0.8
                                  ? Colors.red
                                  : Colors.grey[600],
                              fontWeight: attendancePercentage > 0.8
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: attendancePercentage,
                        backgroundColor: Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation<Color>(
                          attendancePercentage > 0.8
                              ? Colors.red
                              : Theme.of(context).primaryColor,
                        ),
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // View Details button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        // Navigate to event detail screen with normalized data
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EventDetailScreen(
                              event: _normalizeEventData(
                                  event), // Use normalized data here
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('View Details'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Add this method to normalize data for EventDetailScreen
  Map<String, dynamic> _normalizeEventData(Map<String, dynamic> event) {
    final normalizedEvent = Map<String, dynamic>.from(event);

    // Handle field mappings between DB and model
    normalizedEvent['isPopular'] =
        normalizedEvent['is_popular'] ?? normalizedEvent['ispopular'] ?? false;
    normalizedEvent['isFree'] =
        normalizedEvent['is_free'] ?? normalizedEvent['isfree'] ?? true;
    normalizedEvent['gameFormat'] =
        normalizedEvent['game_format'] ?? normalizedEvent['gameformat'] ?? '';
    normalizedEvent['activityAccess'] = normalizedEvent['activity_access'] ??
        normalizedEvent['activityaccess'] ??
        '';
    normalizedEvent['skillLevel'] =
        normalizedEvent['skill_level'] ?? normalizedEvent['skilllevel'] ?? '';
    normalizedEvent['activityType'] = normalizedEvent['activity_type'] ??
        normalizedEvent['activitytype'] ??
        '';

    // Ensure type safety
    if (normalizedEvent['attendees'] is String) {
      normalizedEvent['attendees'] =
          int.tryParse(normalizedEvent['attendees'] as String) ?? 0;
    }
    if (normalizedEvent['capacity'] is String) {
      normalizedEvent['capacity'] =
          int.tryParse(normalizedEvent['capacity'] as String) ?? 0;
    }

    return normalizedEvent;
  }
}
