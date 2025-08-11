import 'package:flutter/material.dart';
import 'package:sport_community_finder/screen/explore_page/community/create_community.dart';
import 'package:sport_community_finder/screen/explore_page/event/create_event.dart';
import 'package:sport_community_finder/screen/explore_page/community/explore_community.dart';
import 'package:sport_community_finder/screen/explore_page/event/explore_event.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final supabase = Supabase.instance.client;

class ExploreScreen extends StatefulWidget {
  final String? initialFilter;
  final List<String>? selectedCategories;
  final bool isEventView;
  final String? locationFilter;
  final bool? showNearbyOnly;
  final double? maxDistance;
  final String? searchQuery;
  // Add new filter parameters
  final String? activityType;
  final String? gameFormat;
  final String? skillLevel;
  final double? minRating;
  final bool? showOnlyActive;

  const ExploreScreen({
    super.key,
    this.initialFilter = 'All Sports',
    this.selectedCategories,
    this.isEventView = false,
    this.locationFilter,
    this.showNearbyOnly = false,
    this.maxDistance = 10.0,
    this.searchQuery,
    // Initialize new filter parameters
    this.activityType,
    this.gameFormat,
    this.skillLevel,
    this.minRating,
    this.showOnlyActive,
  });

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late String _selectedFilter;
  String _sortOption = 'Newest'; // Default sort option
  bool _isSearching = false; // Track search state
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Filter options
  bool _showOnlyUpcoming = false;
  double _maxDistance = 5.0;
  bool _showNearbyOnly = false;

  // New filter state variables
  String? _activityType;
  String? _gameFormat;
  String? _skillLevel;
  double _minRating = 0.0;
  bool _showOnlyActive = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.isEventView ? 1 : 0,
    );

    // Always set default filter to "All" to ensure events are fetched
    _selectedFilter = "All"; // Changed to always default to "All"
    _maxDistance = widget.maxDistance ?? 5.0;
    _showNearbyOnly = widget.showNearbyOnly ?? false;

    // Initialize new filter parameters
    _activityType = widget.activityType;
    _gameFormat = widget.gameFormat;
    _skillLevel = widget.skillLevel;
    _minRating = widget.minRating ?? 0.0;
    _showOnlyActive = widget.showOnlyActive ?? false;

    // Initialize search if provided
    if (widget.searchQuery != null && widget.searchQuery!.isNotEmpty) {
      _searchQuery = widget.searchQuery!;
      _searchController.text = _searchQuery;
      _isSearching = true;
    }

    // Listen to tab changes
    _tabController.addListener(_handleTabChange);
  }

  void _handleTabChange() {
    if (_tabController.indexIsChanging) {
      setState(() {}); // Refresh UI when tab changes
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // Toggle search mode
  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        // Clear search when exiting search mode
        _searchController.clear();
        _searchQuery = '';
      } else {
        // Focus search field when entering search mode
        Future.delayed(const Duration(milliseconds: 100), () {
          FocusScope.of(context).requestFocus(FocusNode());
        });
      }
    });
  }

  // Update search query
  void _updateSearchQuery(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  // Clear search
  void _clearSearch() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
    });
  }

  // Apply search filter
  void _applySearch() {
    if (_searchQuery.trim().isEmpty) return;

    // Apply search by navigating to a new instance with search parameter
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ExploreScreen(
          isEventView: _tabController.index == 1,
          initialFilter: _selectedFilter,
          showNearbyOnly: _showNearbyOnly,
          maxDistance: _maxDistance,
          searchQuery: _searchQuery,
          // Pass through additional filter parameters
          activityType: _activityType,
          gameFormat: _gameFormat,
          skillLevel: _skillLevel,
          minRating: _minRating,
          showOnlyActive: _showOnlyActive,
        ),
      ),
    );
  }

  // Build the app bar based on whether search is active or not
  PreferredSizeWidget _buildAppBar() {
    if (_isSearching) {
      return AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _toggleSearch,
        ),
        title: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: "Search...",
            border: InputBorder.none,
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: _clearSearch,
                  )
                : null,
          ),
          onChanged: _updateSearchQuery,
          onSubmitted: (query) => _applySearch(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: _applySearch,
          ),
        ],
        bottom: _buildTabBar(),
      );
    } else {
      return AppBar(
        title: const Text(
          'Explore',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          // Search button
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search',
            onPressed: _toggleSearch,
          ),
        ],
        bottom: _buildTabBar(),
      );
    }
  }

  // Extracted TabBar widget to avoid duplication
  TabBar _buildTabBar() {
    return TabBar(
      controller: _tabController,
      tabs: const [
        Tab(text: 'Communities'),
        Tab(text: 'Events'),
      ],
    );
  }

  // Helper for building common UI elements
  Widget _buildDraggableHandle() {
    return Container(
      width: 40,
      height: 5,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // Search active indicator
          if (_searchQuery.isNotEmpty && !_isSearching)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Theme.of(context).primaryColor.withOpacity(0.1),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Search results for: "$_searchQuery"',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      // Clear search and refresh
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ExploreScreen(
                            isEventView: _tabController.index == 1,
                          ),
                        ),
                      );
                    },
                    child: const Icon(Icons.clear, size: 18),
                  ),
                ],
              ),
            ),

          // Tab content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Communities tab
                ExploreCommunityScreen(
                  filterCategory: "All Sports", // Default for communities
                  searchQuery: _searchQuery,
                  sortBy: _sortOption,
                ),

                // Events tab - pass null for filterCategory to ensure all events are fetched
                ExploreEventScreen(
                  filterCategory:
                      null, // Pass null explicitly to fetch all events
                  showNearbyOnly: _showNearbyOnly,
                  maxDistance: _maxDistance,
                  searchQuery: _searchQuery,
                  sortBy: _sortOption,
                  showOnlyUpcoming: _showOnlyUpcoming,
                  // Pass new filter parameters
                  activityType: _activityType,
                  gameFormat: _gameFormat,
                  skillLevel: _skillLevel,
                  minRating: _minRating,
                  showOnlyActive: _showOnlyActive,
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Action differs based on current tab
          if (_tabController.index == 0) {
            // Create community
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CreateCommunityScreen(),
              ),
            );
          } else {
            // Create event
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CreateEventScreen(),
              ),
            );
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
