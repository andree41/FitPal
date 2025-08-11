import 'package:flutter/material.dart';
import 'package:sport_community_finder/screen/explore_page/community/community_detail.dart';
import 'package:sport_community_finder/screen/explore_page/community/create_community.dart';
import 'package:sport_community_finder/services/community_service.dart';

class ExploreCommunityScreen extends StatefulWidget {
  final String filterCategory;
  final String? sortBy;
  final String? searchQuery; // Add search query parameter

  const ExploreCommunityScreen({
    super.key,
    this.filterCategory = 'All Sports',
    this.sortBy,
    this.searchQuery, // Add search query parameter
  });

  @override
  State<ExploreCommunityScreen> createState() => _ExploreCommunityScreenState();
}

class _ExploreCommunityScreenState extends State<ExploreCommunityScreen> {
  late String _selectedCategory;
  late String _selectedSort;
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _communities = [];
  String? _searchQuery; // Store search query
  bool _showFeaturedOnly = false; // Add this property

  // Add community service instance
  final CommunityService _communityService = CommunityService();

  @override
  void initState() {
    super.initState();
    // Initialize _selectedCategory with the passed filter
    _selectedCategory = widget.filterCategory;
    _selectedSort = widget.sortBy ?? 'Most Popular';
    _searchQuery = widget.searchQuery; // Initialize search query
    _fetchCommunities();
  }

  @override
  void didUpdateWidget(ExploreCommunityScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update when parent widget passes new values
    if (widget.filterCategory != _selectedCategory) {
      setState(() {
        _selectedCategory = widget.filterCategory;
      });
    }
    if (widget.sortBy != null && widget.sortBy != _selectedSort) {
      setState(() {
        _selectedSort = widget.sortBy!;
      });
    }
    // Update search query when it changes
    if (widget.searchQuery != _searchQuery) {
      setState(() {
        _searchQuery = widget.searchQuery;
      });
    }
  }

  Future<void> _fetchCommunities() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      // Fetch communities using the service
      final communities = await _communityService.getAllCommunities();

      if (mounted) {
        setState(() {
          _communities = communities;
          _isLoading = false;
        });
      }
    } catch (error) {
      debugPrint('Error fetching communities: $error');

      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Could not load communities. Please try again later.';
          _communities = []; // Empty list instead of mock data
        });
      }
    }
  }

  // Function to refresh communities (called by pull-to-refresh)
  Future<void> refreshCommunities() async {
    return _fetchCommunities();
  }

  // Helper method to safely get numeric values with fallbacks
  num _getNumericValue(
      Map<String, dynamic> data, String key, num defaultValue) {
    final value = data[key];
    if (value is num) return value;
    try {
      return num.parse(value.toString());
    } catch (_) {
      return defaultValue;
    }
  }

  // Get filtered and sorted communities with safer handling of potentially missing fields
  List<Map<String, dynamic>> get _filteredCommunities {
    // First apply search filter if query exists
    List<Map<String, dynamic>> filtered = _communities;

    if (_searchQuery != null && _searchQuery!.isNotEmpty) {
      final query = _searchQuery!.toLowerCase();
      filtered = filtered.where((community) {
        // Search in name, description, location, and category
        final name = community['name']?.toString().toLowerCase() ?? '';
        final description =
            community['description']?.toString().toLowerCase() ?? '';
        final location = community['location']?.toString().toLowerCase() ?? '';
        final category = community['category']?.toString().toLowerCase() ?? '';

        return name.contains(query) ||
            description.contains(query) ||
            location.contains(query) ||
            category.contains(query);
      }).toList();
    }

    // If showing featured only, apply feature score filter
    if (_showFeaturedOnly) {
      // Sort by feature_score if available, otherwise fall back to members
      filtered.sort((a, b) {
        final scoreA = a['feature_score'] ?? _getNumericValue(a, 'members', 0);
        final scoreB = b['feature_score'] ?? _getNumericValue(b, 'members', 0);
        return scoreB.compareTo(scoreA);
      });

      // Take only the first 10 for featured view
      filtered = filtered.take(10).toList();
    }
    // Otherwise apply category filter
    else if (_selectedCategory != 'All Sports') {
      filtered = filtered
          .where((community) =>
              community['category'] != null &&
              community['category'] == _selectedCategory)
          .toList();
    }

    // Then sort according to selection with null safety
    switch (_selectedSort) {
      case 'Most Popular':
      case 'Popular':
        filtered.sort((a, b) => _getNumericValue(b, 'members', 0)
            .compareTo(_getNumericValue(a, 'members', 0)));
        break;
      case 'Newest':
        filtered.sort((a, b) {
          final aDate = a['created_at'] != null
              ? DateTime.parse(a['created_at'].toString())
              : DateTime(1900);
          final bDate = b['created_at'] != null
              ? DateTime.parse(b['created_at'].toString())
              : DateTime(1900);
          return bDate.compareTo(aDate);
        });
        break;
      case 'Nearest':
      case 'Distance':
        filtered.sort((a, b) => _getNumericValue(a, 'distance', double.infinity)
            .compareTo(_getNumericValue(b, 'distance', double.infinity)));
        break;
      case 'Highest Rated':
        filtered.sort((a, b) => _getNumericValue(b, 'rating', 0)
            .compareTo(_getNumericValue(a, 'rating', 0)));
        break;
      case 'Most Members':
        filtered.sort((a, b) => _getNumericValue(b, 'members', 0)
            .compareTo(_getNumericValue(a, 'members', 0)));
        break;
    }

    return filtered;
  }

  final List<String> _categories = [
    'All Sports',
    'Basketball',
    'Soccer',
    'Tennis',
    'Running',
    'Cycling',
    'Swimming',
    'Volleyball',
    'Yoga',
  ];

  final List<String> _sortOptions = [
    'Most Popular',
    'Nearest',
    'Highest Rated',
    'Most Members',
  ];

  // Add community to the local list and refresh
  void addCommunity(Map<String, dynamic> community) {
    setState(() {
      // Add to the beginning of the list to show it first
      _communities.insert(0, community);
    });
  }

  // Navigate to create community screen
  void _navigateToCreateCommunity() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateCommunityScreen(
          onCommunityCreated: addCommunity,
        ),
      ),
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
                'Sort Communities',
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
                    groupValue: _selectedSort,
                    onChanged: (String? value) {
                      if (value != null) {
                        setState(() {
                          _selectedSort = value;
                        });
                        Navigator.pop(context);
                      }
                    },
                  ),
                  onTap: () {
                    setState(() {
                      _selectedSort = option;
                    });
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Show filter options bottom sheet
  void _showFilterBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.6,
              minChildSize: 0.4,
              maxChildSize: 0.85,
              expand: false,
              builder: (_, scrollController) {
                return SingleChildScrollView(
                  controller: scrollController,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 20),
                    child: Column(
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
                              'Filter Communities',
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
                                  _selectedCategory = 'All Sports';
                                });
                              },
                              child: const Text('Reset'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Category section
                        Text(
                          'Categories',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 16),

                        // Category chips
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: _categories.map((category) {
                            final isSelected = _selectedCategory == category;

                            return ChoiceChip(
                              label: Text(category),
                              selected: isSelected,
                              onSelected: (selected) {
                                if (selected) {
                                  setModalState(() {
                                    _selectedCategory = category;
                                  });
                                }
                              },
                              backgroundColor: Colors.grey[200],
                              selectedColor:
                                  Theme.of(context).colorScheme.primary,
                              labelStyle: TextStyle(
                                color:
                                    isSelected ? Colors.white : Colors.black87,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 24),
                        const Divider(),
                        const SizedBox(height: 16),

                        // Featured toggle switch
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Featured Communities',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            Switch(
                              value: _showFeaturedOnly,
                              onChanged: (value) {
                                setModalState(() {
                                  _showFeaturedOnly = value;
                                  // Reset category filter when showing featured
                                  if (value) {
                                    _selectedCategory = 'All Sports';
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                        Text(
                          'Show communities ranked by location, rating, and activity',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),

                        const SizedBox(height: 24),
                        const Divider(),
                        const SizedBox(height: 16),

                        // Apply button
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
                              setState(() {
                                // Apply filter changes to main state
                              });
                              Navigator.pop(context);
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
                );
              },
            );
          },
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
                    label: Text(_selectedSort),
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

          // Rest of the UI (RefreshIndicator and list)
          Expanded(
            child: RefreshIndicator(
              onRefresh: refreshCommunities,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                      ? _buildErrorState()
                      : _filteredCommunities.isEmpty
                          ? _buildEmptyState()
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredCommunities.length,
                              itemBuilder: (context, index) {
                                final community = _filteredCommunities[index];
                                return CommunityCard(community: community);
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Colors.red.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            'Something went wrong',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            _errorMessage!,
            style: TextStyle(
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _fetchCommunities,
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No communities found',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery != null && _searchQuery!.isNotEmpty
                ? 'No results matching "$_searchQuery"'
                : 'Try changing your filters',
            style: TextStyle(
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class CommunityCard extends StatefulWidget {
  final Map<String, dynamic> community;

  const CommunityCard({super.key, required this.community});

  @override
  State<CommunityCard> createState() => _CommunityCardState();
}

class _CommunityCardState extends State<CommunityCard> {
  final CommunityService _communityService = CommunityService();
  bool _isJoined = false;
  bool _isLoading = false;
  bool _needsApproval = false;
  String _buttonText = 'Join Community';

  @override
  void initState() {
    super.initState();
    _checkMembershipStatus();
  }

  Future<void> _checkMembershipStatus() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Check if the user has already joined this community
      final joined = _communityService.isJoined(widget.community['id']);
      final isPending =
          _communityService.isRequestPending(widget.community['id']);
      final requiresApproval = widget.community['requires_approval'] == true;

      setState(() {
        _isJoined = joined;
        _needsApproval = requiresApproval;

        // Set appropriate button text
        if (_isJoined) {
          _buttonText = 'Leave Community';
        } else if (isPending) {
          _buttonText = 'Request Pending';
        } else if (_needsApproval) {
          _buttonText = 'Request to Join';
        } else {
          _buttonText = 'Join Community';
        }

        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error checking membership status: $e');
      setState(() {
        _isLoading = false;
        _buttonText = 'Join Community';
      });
    }
  }

  Future<void> _toggleMembership() async {
    setState(() {
      _isLoading = true;
    });

    try {
      if (_isJoined) {
        // Leave community logic
        await _communityService.leaveCommunity(widget.community['id']);
        setState(() {
          _isJoined = false;
          _buttonText = _needsApproval ? 'Request to Join' : 'Join Community';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('You left ${widget.community['name']}')),
        );
      } else {
        // Join community logic
        if (_needsApproval) {
          // Handle request to join
          _communityService.requestToJoin(widget.community);
          setState(() {
            _buttonText = 'Request Pending';
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content:
                    Text('Request sent to join ${widget.community['name']}')),
          );
        } else {
          // Direct join
          await _communityService.joinCommunity(widget.community);
          setState(() {
            _isJoined = true;
            _buttonText = 'Leave Community';
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('You joined ${widget.community['name']}')),
          );
        }
      }
    } catch (e) {
      debugPrint('Error toggling membership: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get safe values with fallbacks
    final String imageUrl = widget.community['image']?.toString() ?? '';
    final String name =
        widget.community['name']?.toString() ?? 'Unnamed Community';
    final String category =
        widget.community['category']?.toString() ?? 'Uncategorized';
    final String location =
        widget.community['location']?.toString() ?? 'Unknown Location';
    final String description = widget.community['description']?.toString() ??
        'No description available';

    // Safely handle distance which might be null
    final distance = widget.community['distance'];
    final num members =
        widget.community['members'] is num ? widget.community['members'] : 0;
    final num rating =
        widget.community['rating'] is num ? widget.community['rating'] : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.05 * 255).toInt()),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  CommunityDetailScreen(community: widget.community),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Community image with improved error handling
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              child: imageUrl.isEmpty
                  ? Container(
                      height: 160,
                      color: Colors.grey.shade300,
                      child:
                          const Center(child: Icon(Icons.image_not_supported)),
                    )
                  : Image.network(
                      imageUrl,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        debugPrint('Error loading image: $error');
                        return Container(
                          height: 160,
                          color: Colors.grey.shade300,
                          child: const Center(child: Icon(Icons.broken_image)),
                        );
                      },
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          height: 160,
                          color: Colors.grey.shade200,
                          child: Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                      (loadingProgress.expectedTotalBytes ?? 1)
                                  : null,
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category chip
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withAlpha((0.1 * 255).toInt()),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      category,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Community name
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Location
                  Row(
                    children: [
                      const Icon(Icons.location_on,
                          size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          location,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // Only show distance if available
                      if (distance != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          '${distance.toStringAsFixed(1)} mi',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Members and rating
                  Row(
                    children: [
                      const Icon(Icons.people, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        '$members members',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Icon(Icons.star, size: 14, color: Colors.amber),
                      const SizedBox(width: 4),
                      Text(
                        rating > 0 ? rating.toStringAsFixed(1) : 'No ratings',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Description
                  Text(
                    description,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 16),
                  // Join button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading
                          ? null
                          : () {
                              if (_buttonText == 'Request Pending') {
                                // Show a message or dialog explaining the pending status
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Your request is still pending approval'),
                                  ),
                                );
                              } else {
                                _toggleMembership();
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        backgroundColor: _isJoined
                            ? Colors
                                .grey.shade400 // Changed from redAccent to grey
                            : Theme.of(context).colorScheme.primary,
                        foregroundColor:
                            Colors.white, // Ensure text is white for visibility
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _buttonText,
                              style: const TextStyle(
                                color:
                                    Colors.white, // Explicitly set text color
                              ),
                            ),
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
}
