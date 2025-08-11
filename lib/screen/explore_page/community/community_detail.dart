import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sport_community_finder/repositories/chat_repository.dart';
import 'package:sport_community_finder/screen/explore_page/community/create_community.dart';
import 'package:sport_community_finder/screen/explore_page/event/create_event.dart';
import 'package:sport_community_finder/screen/explore_page/rsvp.dart';
import 'package:sport_community_finder/screen/explore_page/user_profile.dart';
import 'package:sport_community_finder/screen/home_page/chat_page/chat.dart';
import 'package:sport_community_finder/services/community_service.dart';
import 'package:sport_community_finder/services/notification_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sport_community_finder/repositories/notification_repository.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:math' as math;

class CommunityDetailScreen extends StatefulWidget {
  final Map<String, dynamic> community;

  const CommunityDetailScreen({super.key, required this.community});

  @override
  State<CommunityDetailScreen> createState() => _CommunityDetailScreenState();
}

class _CommunityDetailScreenState extends State<CommunityDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isJoined = false;
  bool _isRequestPending = false;
  bool _isOrganizer = false; // Add this state variable
  bool _checkingOrganizerStatus = true; // Track the loading state
  bool _isMember = false; // Add this state variable
  double _userRating = 0; // Add this state variable
  bool _isRatingCommunity = false; // Add this state variable
  double _distanceMiles = 0.0;
  bool _calculatingDistance = true;

  // Supabase client
  final _supabase = Supabase.instance.client;
  final communityService = CommunityService();

  // Data states
  List<Map<String, dynamic>> _events = [];
  List<Map<String, dynamic>> _members = [];
  bool _loadingEvents = true;
  bool _loadingMembers = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _checkJoinStatus();
    _checkOrganizerStatus(); // Add this call
    _fetchEvents();
    _fetchMembers();
    _getCurrentUserRating(); // Add this call
    _calculateDistance(); // Add this call
  }

  // Check if the current user is an organizer
  Future<void> _checkOrganizerStatus() async {
    setState(() {
      _checkingOrganizerStatus = true;
    });

    try {
      final isOrganizer =
          await communityService.isOrganizer(widget.community['id']);

      if (mounted) {
        setState(() {
          _isOrganizer = isOrganizer;
          _checkingOrganizerStatus = false;
        });
      }
    } catch (e) {
      debugPrint('Error checking organizer status: $e');
      if (mounted) {
        setState(() {
          _isOrganizer = false;
          _checkingOrganizerStatus = false;
        });
      }
    }
  }

  // Get the current user's rating for this community
  Future<void> _getCurrentUserRating() async {
    try {
      // Check if we're already a member
      if (_isJoined) {
        _isMember = true;
      } else {
        final isMember = communityService.isJoined(widget.community['id']);
        setState(() {
          _isMember = isMember;
        });
      }

      // For a real implementation, you would fetch the user's existing rating from a ratings table
      // But for simplicity, we'll just use the community's overall rating as a starting point
      final rating = widget.community['rating'] ?? 0.0;
      setState(() {
        _userRating =
            rating is int ? rating.toDouble() : (rating as num).toDouble();
      });
    } catch (e) {
      debugPrint('Error getting current user rating: $e');
    }
  }

  Future<void> _submitRating(double rating) async {
    if (!_isMember) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Only members can rate communities'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isRatingCommunity = true;
    });

    try {
      await communityService.rateCommunity(widget.community['id'], rating);

      // Update local state
      setState(() {
        widget.community['rating'] = rating;
        _userRating = rating;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thank you for your rating!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error submitting rating: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isRatingCommunity = false;
      });
    }
  }

  // Navigate to edit community screen
  Future<void> _navigateToEditCommunity() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateCommunityScreen(
          community: widget.community,
          onCommunityCreated: (updatedCommunity) {
            // Update the community data in the parent widget
            setState(() {
              // Create a new map with all updated fields
              final Map<String, dynamic> newCommunity = {
                ...widget.community,
                ...updatedCommunity,
              };

              // Update the widget.community reference (indirectly)
              widget.community.clear();
              widget.community.addAll(newCommunity);
            });
          },
          onCommunityDeleted: (deletedCommunityId) {
            // Pop back to previous screen since community is deleted
            Navigator.pop(context);
          },
        ),
      ),
    );

    // If we got a result back, refresh the data
    if (result != null) {
      // Refresh members list
      _fetchMembers();

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Community updated successfully')),
        );
      }
    }
  }

  Future<void> _handleJoinCommunity() async {
    try {
      final communityService = CommunityService();
      await communityService.joinCommunity(widget.community);

      // Show notification
      final notificationService = NotificationService();
      await notificationService.showNotification(
        id: widget.community['id'].hashCode,
        title: 'Joined Community',
        body: 'You joined ${widget.community['name']}',
        payload: 'community_${widget.community['id']}',
      );

      // Save to database
      await NotificationRepository.createNotification(
        userId: Supabase.instance.client.auth.currentUser!.id,
        type: 'community_joined',
        content: 'You joined ${widget.community['name']}',
        relatedId: widget.community['id'],
      );

      setState(() {
        _isMember = true;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error joining community: $e')),
      );
    }
  }

  Future<void> _handleLeaveCommunity() async {
    try {
      final communityService = CommunityService();
      await communityService.leaveCommunity(widget.community['id']);

      // Show notification
      final notificationService = NotificationService();
      await notificationService.showNotification(
        id: widget.community['id'].hashCode,
        title: 'Left Community',
        body: 'You left ${widget.community['name']}',
        payload: 'community_${widget.community['id']}',
      );

      setState(() {
        _isMember = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error leaving community: $e')),
      );
    }
  }

  // Show organizer actions (edit/delete)
  void _showOrganizerActions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit Community'),
              onTap: () {
                Navigator.pop(context);
                _navigateToEditCommunity();
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text(
                'Delete Community',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _confirmDeleteCommunity();
              },
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  // Confirm delete community
  void _confirmDeleteCommunity() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Community'),
        content: const Text(
            'Are you sure you want to delete this community? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteCommunity();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
  }

  // Delete the community
  Future<void> _deleteCommunity() async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Deleting community...'),
            ],
          ),
        ),
      );

      await communityService.deleteCommunity(widget.community['id']);

      // Dismiss loading dialog
      if (mounted) {
        Navigator.pop(context); // Pop the loading dialog

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Community deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );

        // Pop back to the previous screen
        Navigator.pop(context);
      }
    } catch (e) {
      // Dismiss loading dialog
      if (mounted) {
        Navigator.pop(context); // Pop the loading dialog

        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete community: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Fetch events for this community
  Future<void> _fetchEvents() async {
    setState(() {
      _loadingEvents = true;
    });

    try {
      debugPrint(
          'Fetching events for community: ${widget.community['id']} named: ${widget.community['name']}');

      // Try with community_name instead (since this is the column that exists in your schema)
      final response = await _supabase
          .from('events')
          .select()
          .eq(
              'community_name',
              widget
                  .community['name']) // Use community_name instead of community
          .order('date');

      setState(() {
        _events = List<Map<String, dynamic>>.from(response);
        _loadingEvents = false;
      });

      debugPrint('Found ${_events.length} events for this community');
    } catch (e) {
      debugPrint('Error fetching events by community_name: $e');

      // Try alternative approach - get all events created by the same user
      try {
        // First get the community creator
        final communityCreator = widget.community['user_id'];

        if (communityCreator != null) {
          debugPrint(
              'Trying to fetch events by community creator: $communityCreator');

          final response = await _supabase
              .from('events')
              .select()
              .eq('created_by', communityCreator)
              .order('date');

          setState(() {
            _events = List<Map<String, dynamic>>.from(response);
            _loadingEvents = false;
          });

          debugPrint('Found ${_events.length} events by the community creator');
        } else {
          // If we can't find by creator, just get the last few events
          debugPrint('Fallback: fetching recent events');

          final response = await _supabase
              .from('events')
              .select()
              .order('created_at', ascending: false)
              .limit(10);

          // Then filter on client-side by community name
          final filteredEvents = response
              .where((event) =>
                  event['community_name'] == widget.community['name'] ||
                  event['category'] == widget.community['category'])
              .toList();

          setState(() {
            _events = List<Map<String, dynamic>>.from(filteredEvents);
            _loadingEvents = false;
          });

          debugPrint(
              'Found ${_events.length} events using client-side filtering');
        }
      } catch (innerError) {
        debugPrint('Error with alternative event fetching: $innerError');

        setState(() {
          _loadingEvents = false;
          _events = []; // Set empty array on complete failure
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not load events: ${e.toString()}')),
          );
        }
      }
    }
  }

  // Fetch members for this community
  Future<void> _fetchMembers() async {
    setState(() {
      _loadingMembers = true;
    });

    try {
      // Try using a simpler query first without the join
      final response = await _supabase
          .from('community_members')
          .select('*, user_id')
          .eq('community_id', widget.community['id']);

      if (response.isEmpty) {
        setState(() {
          _members = _getMockMembers(); // Use mock data if no real data
          _loadingMembers = false;
        });
        return;
      }

      // Get profile information for each member
      List<Map<String, dynamic>> formattedMembers = [];
      for (var member in response) {
        try {
          final profileResponse = await _supabase
              .from('profiles')
              .select()
              .eq('id', member['user_id'])
              .single();

          formattedMembers.add({
            'id': member['user_id'],
            'name': profileResponse['full_name'] ?? 'Anonymous',
            'role': member['role'] ?? 'Member',
            'image': profileResponse['avatar_url'] ??
                'https://ui-avatars.com/api/?name=${profileResponse['full_name'] ?? 'Anonymous'}',
            'joined': _formatJoinedDate(member['joined_at']),
          });
        } catch (e) {
          debugPrint('Error fetching profile: $e');
          // Add a default profile if we can't find the real one
          formattedMembers.add({
            'id': member['user_id'],
            'name': 'Anonymous User',
            'role': member['role'] ?? 'Member',
            'image': 'https://ui-avatars.com/api/?name=Anonymous',
            'joined': _formatJoinedDate(member['joined_at']),
          });
        }
      }

      setState(() {
        _members = formattedMembers;
        _loadingMembers = false;
      });
    } catch (e) {
      debugPrint('Error loading members: $e');
      // Fallback to mock data if there's an error
      setState(() {
        _members = _getMockMembers();
        _loadingMembers = false;
      });
    }
  }

  // Format joined date from timestamp
  String _formatJoinedDate(String? timestamp) {
    if (timestamp == null) return 'Recently';

    try {
      final joinedDate = DateTime.parse(timestamp);
      final now = DateTime.now();
      final difference = now.difference(joinedDate);

      if (difference.inDays < 1) {
        return 'Today';
      } else if (difference.inDays < 30) {
        return '${difference.inDays} days ago';
      } else if (difference.inDays < 365) {
        final months = (difference.inDays / 30).floor();
        return '$months ${months == 1 ? 'month' : 'months'} ago';
      } else {
        final years = (difference.inDays / 365).floor();
        return '$years ${years == 1 ? 'year' : 'years'} ago';
      }
    } catch (_) {
      return 'Recently';
    }
  }

  // Fallback mock data for members
  List<Map<String, dynamic>> _getMockMembers() {
    return [
      {
        'id': '1',
        'name': 'Sarah Johnson',
        'role': 'Organizer',
        'image': 'https://randomuser.me/api/portraits/women/12.jpg',
        'joined': '6 months ago',
      },
      {
        'id': '2',
        'name': 'Michael Chen',
        'role': 'Co-Organizer',
        'image': 'https://randomuser.me/api/portraits/men/32.jpg',
        'joined': '5 months ago',
      },
      {
        'id': '3',
        'name': 'Jessica Lee',
        'role': 'Member',
        'image': 'https://randomuser.me/api/portraits/women/44.jpg',
        'joined': '4 months ago',
      },
      {
        'id': '4',
        'name': 'David Brown',
        'role': 'Member',
        'image': 'https://randomuser.me/api/portraits/men/22.jpg',
        'joined': '3 months ago',
      },
      {
        'id': '5',
        'name': 'Amanda Garcia',
        'role': 'Member',
        'image': 'https://randomuser.me/api/portraits/women/28.jpg',
        'joined': '2 months ago',
      },
      {
        'id': '6',
        'name': 'James Wilson',
        'role': 'Member',
        'image': 'https://randomuser.me/api/portraits/men/45.jpg',
        'joined': '1 month ago',
      },
    ];
  }

  void _checkJoinStatus() {
    // Check if the user has joined this community
    setState(() {
      _isJoined = communityService.isJoined(widget.community['id']);
      _isRequestPending =
          communityService.isRequestPending(widget.community['id']);
    });
  }

  void _shareCommunity() async {
    await Share.share(
      'Join ${widget.community['name']} on SportFinder! ${widget.community['description']}',
      subject: 'Check out this sports community!',
    );
  }

  void _shareEvent(Map<String, dynamic> event) async {
    await Share.share(
      '${event['name']} at ${event['location']} on ${event['date']}. Join me!',
      subject: 'Check out this sports event!',
    );
  }

  void _joinCommunity() async {
    final bool requiresApproval = widget.community['requiresApproval'] ?? false;

    if (requiresApproval && !_isJoined && !_isRequestPending) {
      // Show approval required dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Request to Join'),
          content: const Text(
              'This community requires approval to join. Submit a request?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _submitJoinRequest();
              },
              child: const Text('Submit Request'),
            ),
          ],
        ),
      );
    } else if (_isJoined) {
      _confirmLeave();
    } else {
      // Direct join for communities that don't require approval
      setState(() {
        _isJoined = true;
        communityService.joinCommunity(widget.community);

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('You have joined ${widget.community["name"]}!'),
            duration: const Duration(seconds: 2),
          ),
        );
      });
    }
  }

  void _submitJoinRequest() {
    setState(() {
      _isRequestPending = true;
      communityService.requestToJoin(widget.community['id']);

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Join request sent to ${widget.community['name']} admins'),
        ),
      );
    });
  }

  void _confirmLeave() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Community'),
        content:
            Text('Are you sure you want to leave ${widget.community['name']}?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              setState(() {
                _isJoined = false;
                _isRequestPending = false;
                communityService.leaveCommunity(widget.community['id']);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('You have left ${widget.community['name']}'),
                  ),
                );
              });
            },
            child: Text('Leave', style: TextStyle(color: Colors.grey[700])),
          ),
        ],
      ),
    );
  }

  // Calculate distance using Haversine formula
  double _calculateHaversineDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 3958.8; // miles

    // Convert to radians
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    // Apply Haversine formula - use math.sin instead of sin
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.asin(math.sqrt(a));

    return earthRadius * c;
  }

  // Convert degrees to radians
  double _toRadians(double degree) {
    return degree * math.pi / 180;
  }

  // Calculate distance between user and community
  Future<void> _calculateDistance() async {
    setState(() {
      _calculatingDistance = true;
    });

    try {
      final communityLat = widget.community['latitude'];
      final communityLng = widget.community['longitude'];

      // If community doesn't have coordinates, exit early
      if (communityLat == null || communityLng == null) {
        setState(() {
          _distanceMiles = widget.community['distance'] ?? 0.0;
          _calculatingDistance = false;
        });
        return;
      }

      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          // Use existing distance if permission denied
          setState(() {
            _distanceMiles = widget.community['distance'] ?? 0.0;
            _calculatingDistance = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        // Use existing distance if permission permanently denied
        setState(() {
          _distanceMiles = widget.community['distance'] ?? 0.0;
          _calculatingDistance = false;
        });
        return;
      }

      // Get user's current position
      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      // Calculate distance
      final distance = _calculateHaversineDistance(
        position.latitude,
        position.longitude,
        communityLat,
        communityLng,
      );

      // Update state with calculated distance
      if (mounted) {
        setState(() {
          _distanceMiles = double.parse(distance.toStringAsFixed(1));
          _calculatingDistance = false;

          // Update the community object with new distance
          widget.community['distance'] = _distanceMiles;
        });
      }
    } catch (e) {
      debugPrint('Error calculating distance: $e');
      if (mounted) {
        setState(() {
          _distanceMiles = widget.community['distance'] ?? 0.0;
          _calculatingDistance = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Community header with image and basic info
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Community image
                  Image.network(
                    widget.community['image'],
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey[300],
                        child: const Icon(Icons.broken_image, size: 40),
                      );
                    },
                  ),
                  // Gradient overlay for better text visibility
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withAlpha(179),
                        ],
                      ),
                    ),
                  ),
                  // Community name and category at bottom
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color:
                                Theme.of(context).colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            widget.community['category'],
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.community['name'],
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              // Only show manage button if user is organizer or checking status
              if (_isOrganizer || _checkingOrganizerStatus)
                IconButton(
                  icon: _checkingOrganizerStatus
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.settings),
                  tooltip: 'Manage Community',
                  onPressed:
                      _checkingOrganizerStatus ? null : _showOrganizerActions,
                ),
              IconButton(
                icon: const Icon(Icons.share),
                onPressed: _shareCommunity,
              ),
            ],
          ),

          // Community stats row
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatColumn(
                      widget.community['members'].toString(), 'Members'),
                  _buildStatColumn(
                      widget.community['rating'].toString(), 'Rating'),
                  _buildStatColumn(
                      '${_distanceMiles.toString()} mi', 'Distance'),
                ],
              ),
            ),
          ),

          // Join button
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _joinCommunity,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isRequestPending
                            ? Colors.amber
                            : _isJoined
                                ? Colors.grey[200]
                                : Theme.of(context).colorScheme.primary,
                        foregroundColor: _isRequestPending
                            ? Colors.black
                            : _isJoined
                                ? Colors.grey[700]
                                : Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(
                          color: _isJoined
                              ? Colors.grey[400]!
                              : Colors.transparent,
                          width: 1.0,
                        ),
                      ),
                      child: Text(_isRequestPending
                          ? 'Request Pending'
                          : _isJoined
                              ? 'Leave Community'
                              : 'Join Community'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    icon: const Icon(Icons.chat_bubble_outline),
                    onPressed: () {
                      // Show loading indicator
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (context) => const AlertDialog(
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 16),
                              Text('Preparing community chat...'),
                            ],
                          ),
                        ),
                      );

                      // Get or create community chat
                      _openCommunityChat();
                    },
                    tooltip: 'Message',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.grey[200],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Tab bar
          SliverToBoxAdapter(
            child: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'About'),
                Tab(text: 'Events'),
                Tab(text: 'Members'),
              ],
              indicatorColor: Theme.of(context).colorScheme.primary,
              labelColor: Theme.of(context).colorScheme.primary,
              unselectedLabelColor: Colors.grey,
            ),
          ),

          // Tab content
          SliverFillRemaining(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildAboutTab(),
                _buildEventsTab(),
                _buildMembersTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String value, String label) {
    // For distance column, show loading indicator when calculating
    if (label == 'Distance' && _calculatingDistance) {
      return Column(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 12,
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildAboutTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Member Rating Section (only show if user is a member)
        if (_isMember) ...[
          const Text(
            'Rate this Community',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildRatingBar(
                  initialRating: _userRating,
                  onRatingUpdate: (rating) {
                    setState(() {
                      _userRating = rating;
                    });
                    // Submit the rating when user selects it
                    _submitRating(rating);
                  },
                ),
              ),
              const SizedBox(width: 8),
              if (_isRatingCommunity)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              else
                Text(
                  _userRating.toStringAsFixed(1),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
        ],

        // Description section
        const Text(
          'About',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.community['description'],
          style: TextStyle(
            color: Colors.grey[800],
            height: 1.5,
          ),
        ),

        const SizedBox(height: 24),

        // Location section
        const Text(
          'Location',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              Icons.location_on,
              size: 16,
              color: Colors.grey[600],
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                widget.community['location'],
                style: TextStyle(
                  color: Colors.grey[600],
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        // Contact information
        const Text(
          'Contact',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        _buildContactItem(Icons.person, 'Community Organizer', 'John Smith'),
        const SizedBox(height: 8),
        _buildContactItem(Icons.email, 'Email',
            'info@${widget.community['name'].toString().toLowerCase().replaceAll(' ', '')}.com'),
        const SizedBox(height: 8),
        _buildContactItem(Icons.phone, 'Phone', '(123) 456-7890'),

        const SizedBox(height: 24),

        // Rules section
        const Text(
          'Community Rules',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        _buildRuleItem('Be respectful to all members'),
        _buildRuleItem('Arrive on time to scheduled events'),
        _buildRuleItem('Clean up after yourself'),
        _buildRuleItem('Notify organizers if you can\'t make it to an event'),
        _buildRuleItem('Have fun!'),
      ],
    );
  }

  // Build a rating bar widget
  Widget _buildRatingBar({
    required double initialRating,
    required Function(double) onRatingUpdate,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        return IconButton(
          icon: Icon(
            index < initialRating ? Icons.star : Icons.star_border,
            color: index < initialRating ? Colors.amber : Colors.grey,
            size: 30,
          ),
          onPressed: () {
            // Rating is 1-based (not 0-based)
            onRatingUpdate(index + 1);
          },
        );
      }),
    );
  }

  Widget _buildContactItem(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRuleItem(String rule) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle,
            size: 16,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(rule),
          ),
        ],
      ),
    );
  }

  Widget _buildEventsTab() {
    if (_loadingEvents) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_events.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.event_busy,
              size: 72,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No events scheduled',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        CreateEventScreen(community: widget.community),
                  ),
                ).then((_) => _fetchEvents());
              },
              icon: const Icon(Icons.add),
              label: const Text('Create an Event'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _events.length + 1, // +1 for the create event button
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        CreateEventScreen(community: widget.community),
                  ),
                ).then((_) => _fetchEvents());
              },
              icon: const Icon(Icons.add),
              label: const Text('Create Event'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          );
        }

        final event = _events[index - 1];
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: InkWell(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Open event: ${event['name']}')),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Event image
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                  child: Image.network(
                    event['image_url'] ??
                        'https://via.placeholder.com/400x200?text=Event',
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 120,
                        color: Colors.grey[300],
                        child: const Center(child: Icon(Icons.broken_image)),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event['name'] ?? 'Untitled Event',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.calendar_today,
                              size: 16, color: Colors.grey[600]),
                          const SizedBox(width: 8),
                          Text(
                            event['date'] ?? 'Date TBD',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.location_on,
                              size: 16, color: Colors.grey[600]),
                          const SizedBox(width: 8),
                          Text(
                            event['location'] ?? 'Location TBD',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.people, size: 16, color: Colors.grey[600]),
                          const SizedBox(width: 8),
                          Text(
                            '${event['attendees'] ?? 0}/${event['capacity'] ?? 'unlimited'} attending',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Progress bar
                      LinearProgressIndicator(
                        value: (event['attendees'] ?? 0) /
                            (event['capacity'] ?? 100),
                        backgroundColor: Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation<Color>(
                            Theme.of(context).colorScheme.primary),
                      ),
                      const SizedBox(height: 16),
                      // Buttons
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => RSVPScreen(
                                      event: event,
                                      community: widget.community,
                                    ),
                                  ),
                                );

                                if (result != null) {
                                  // Refresh the events after RSVP
                                  _fetchEvents();
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    Theme.of(context).colorScheme.primary,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('RSVP'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.share),
                            onPressed: () => _shareEvent(event),
                            tooltip: 'Share Event',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMembersTab() {
    if (_loadingMembers) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_members.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 72,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No members yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _members.length + 1, // +1 for search bar
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search members',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          );
        }

        final member = _members[index - 1];
        return ListTile(
          leading: CircleAvatar(
            backgroundImage: NetworkImage(member['image']),
            onBackgroundImageError: (_, __) {},
          ),
          title: Text(
            member['name'],
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                member['role'],
                style: TextStyle(
                  color:
                      member['role'] == 'Organizer' || member['role'] == 'Admin'
                          ? Theme.of(context).colorScheme.primary
                          : null,
                ),
              ),
              Text(
                'Joined ${member['joined']}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          trailing: IconButton(
            icon: const Icon(Icons.message_outlined),
            onPressed: () {
              // Navigate to chat screen with member data
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChatScreen(
                    chat: {
                      'id': member['id'],
                      'name': member['name'],
                      'avatar': member['image'],
                      'lastMessage': 'Start a conversation',
                      'lastMessageTime': 'Now',
                    },
                  ),
                ),
              );
            },
          ),
          onTap: () {
            // Navigate to user profile when tapping on a member
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => UserProfileScreen(user: member),
              ),
            );
          },
        );
      },
    );
  }

  // Add this method to handle community chat navigation
  Future<void> _openCommunityChat() async {
    try {
      final communityId = widget.community['id'];
      final communityName = widget.community['name'];
      final communityImage = widget.community['image'];

      if (communityId == null || communityId.toString().trim().isEmpty) {
        throw Exception('Invalid community ID');
      }

      // Get or create community chat
      final chatInfo = await ChatRepository.prepareCommunityChat(
        communityId: communityId,
        communityName: communityName,
        communityImage: communityImage,
      );

      // Close loading dialog
      Navigator.pop(context);

      if (chatInfo['id'] == null) {
        throw Exception('Failed to prepare community chat');
      }

      // Navigate to chat screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            chat: {
              'id': chatInfo['id'],
              'name': chatInfo['name'],
              'avatar': chatInfo['avatar'],
              'isGroup': true,
              'communityId':
                  communityId, // Fix: use communityId instead of community
            },
          ),
        ),
      );

      // Show feedback if this is a new chat
      if (chatInfo['isNew'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('New community chat created'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      // Close loading dialog if open
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      // Show error with retry option
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'RETRY',
            textColor: Colors.white,
            onPressed: _openCommunityChat,
          ),
        ),
      );
    }
  }
}
