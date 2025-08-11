import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sport_community_finder/screen/explore_page/rsvp.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../services/event_service.dart';
import 'create_event.dart';
import 'package:sport_community_finder/screen/explore_page/event/event_completion_success.dart';

class EventDetailScreen extends StatefulWidget {
  final Map<String, dynamic> event;

  const EventDetailScreen({
    super.key,
    required this.event,
  });

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late GoogleMapController _mapController;
  final Set<Marker> _markers = {};
  LatLng _eventLocation = const LatLng(37.7749, -122.4194);
  bool _isLoading = false;
  final _eventService = EventService();
  final _supabase = Supabase.instance.client;
  bool _isCurrentUserCreator = false;
  String? _selectedRole;
  final TextEditingController _resultController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _setupMapLocation();
    _checkIfUserIsCreator();
  }

  @override
  void dispose() {
    _resultController.dispose();
    super.dispose();
  }

  // Check if current user is the creator of this event
  Future<void> _checkIfUserIsCreator() async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser != null && widget.event['created_by'] != null) {
      setState(() {
        _isCurrentUserCreator =
            currentUser.id == widget.event['created_by'].toString();
      });
    }
  }

  void _setupMapLocation() {
    // In a real app, you would geocode the address or use stored coordinates
    // For this example, we'll generate coordinates based on the event location
    if (widget.event['location'].toString().contains('Stadium')) {
      _eventLocation = const LatLng(37.7749, -122.4194);
    } else if (widget.event['location'].toString().contains('Park')) {
      _eventLocation = const LatLng(37.7739, -122.4312);
    } else if (widget.event['location'].toString().contains('Center')) {
      _eventLocation = const LatLng(37.7833, -122.4167);
    } else {
      _eventLocation = const LatLng(37.7749, -122.4194);
    }

    _markers.add(
      Marker(
        markerId: MarkerId(widget.event['name'].toString()),
        position: _eventLocation,
        infoWindow: InfoWindow(title: widget.event['name']),
      ),
    );
  }

  // Navigate to edit screen
  Future<void> _editEvent() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateEventScreen(
          eventToEdit: widget.event,
        ),
      ),
    );

    if (result != null) {
      if (result['deleted'] == true) {
        // Event was deleted, go back to events list
        Navigator.pop(context, {'deleted': true});
      } else {
        // Event was updated, refresh the data
        setState(() {
          // Update the current event data with the returned data
          widget.event.addAll(result);
        });
      }
    }
  }

  // Delete event
  Future<void> _deleteEvent() async {
    if (widget.event['id'] == null) return;

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Event'),
            content: const Text(
                'Are you sure you want to delete this event? This action cannot be undone.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('CANCEL'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child:
                    const Text('DELETE', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await _eventService.deleteEvent(widget.event['id'].toString());

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Event deleted successfully')),
      );

      // Go back to events list
      Navigator.pop(context, {'deleted': true});
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete event: ${e.toString()}')),
      );
    }
  }

  // Method to show the completion dialog
  void _showCompletionDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Mark Event as Completed'),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Your Role:'),
                    const SizedBox(height: 8),
                    // Role selection chips
                    Wrap(
                      spacing: 8,
                      children: [
                        _buildRoleChip('Participant', setState),
                        _buildRoleChip('Team Captain', setState),
                        _buildRoleChip('Competitor', setState),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Result input field
                    TextField(
                      controller: _resultController,
                      decoration: const InputDecoration(
                        labelText: 'Result/Outcome',
                        hintText: 'e.g., "Won 3-2" or "Completed 5K run"',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                  ],
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () {
                _submitCompletionData();
                Navigator.pop(context);
              },
              child: const Text('SUBMIT'),
            ),
          ],
        );
      },
    );
  }

  // Helper method to build role selection chips
  Widget _buildRoleChip(String role, StateSetter setState) {
    final isSelected = _selectedRole == role;

    return FilterChip(
      label: Text(role),
      selected: isSelected,
      onSelected: (bool selected) {
        setState(() {
          _selectedRole = selected ? role : null;
        });
      },
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      selectedColor: Theme.of(context).colorScheme.primaryContainer,
      checkmarkColor: Theme.of(context).colorScheme.primary,
    );
  }

  // Method to handle submission of completion data
  void _submitCompletionData() async {
    if (_selectedRole == null || _resultController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select a role and enter a result')),
      );
      return;
    }

    final eventId = widget.event['id'].toString();
    final userRole = _selectedRole!;
    final result = _resultController.text.trim();

    try {
      setState(() {
        _isLoading = true;
      });

      // Use the event service to mark as complete
      final completedEvent =
          await _eventService.markEventAsComplete(eventId, userRole, result);

      setState(() {
        _isLoading = false;
      });

      // Reset form
      _selectedRole = null;
      _resultController.clear();

      // Navigate to success screen
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => EventCompletionSuccessScreen(
            event: {...widget.event, ...completedEvent},
            userRole: userRole,
            result: result,
          ),
        ),
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error marking event as complete: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Safely parse the date with null handling
    final eventDate = widget.event['date'] != null
        ? DateTime.parse(widget.event['date'].toString())
        : DateTime.now();
    final formattedDate = DateFormat('EEEE, MMMM d, y').format(eventDate);
    final formattedTime = DateFormat('h:mm a').format(eventDate);

    // Calculate attendance percentage with null safety
    final attendees = widget.event['attendees'] is int
        ? widget.event['attendees'] as int
        : (int.tryParse(widget.event['attendees']?.toString() ?? '0') ?? 0);

    final capacity = widget.event['capacity'] is int
        ? widget.event['capacity'] as int
        : (int.tryParse(widget.event['capacity']?.toString() ?? '1') ?? 1);

    // Avoid division by zero
    final attendancePercentage = capacity > 0 ? attendees / capacity : 0.0;

    // Safely handle boolean values
    final isPopular = widget.event['isPopular'] == true;
    final isFree = widget.event['isFree'] != false; // Default to true if null

    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                // App bar with event image
                SliverAppBar(
                  expandedHeight: 200,
                  pinned: true,
                  flexibleSpace: FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Event image with error handling
                        Image.network(
                          widget.event['image'] ??
                              widget.event['imageUrl'] ??
                              '',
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
                                Colors.black.withOpacity(0.7),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    // Show edit button if current user is creator
                    if (_isCurrentUserCreator)
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: _editEvent,
                      ),
                    // Show delete button if current user is creator
                    if (_isCurrentUserCreator)
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: _deleteEvent,
                      ),
                    IconButton(
                      icon: const Icon(Icons.share),
                      onPressed: () {
                        _shareEvent();
                      },
                    ),
                  ],
                ),

                // Event details
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Event name with null safety
                        Text(
                          widget.event['name'] ?? 'Untitled Event',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Category badge with null safety
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color:
                                Theme.of(context).colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            widget.event['category'] ?? 'General',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Safe info rows with null checks
                        _buildInfoRow(
                            Icons.calendar_today, 'Date', formattedDate),
                        const SizedBox(height: 8),
                        _buildInfoRow(Icons.access_time, 'Time', formattedTime),
                        const SizedBox(height: 8),
                        _buildInfoRow(
                            Icons.location_on,
                            'Location',
                            widget.event['location'] ??
                                'Location not specified'),
                        const SizedBox(height: 8),
                        _buildInfoRow(
                            Icons.people,
                            'Organizer',
                            widget.event['organizer'] ??
                                widget.event['community_name'] ??
                                'Unknown organizer'),

                        // Add map to show location
                        _buildLocationMap(),

                        const SizedBox(height: 24),

                        // Event tags section
                        _buildEventTags(),

                        const SizedBox(height: 24),

                        // Attendance tracker with null safety
                        Text(
                          'Attendance',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '$attendees/$capacity attending',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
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
                                : Theme.of(context).colorScheme.primary,
                          ),
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(4),
                        ),

                        const SizedBox(height: 24),

                        // Description with null safety
                        Text(
                          'About this event',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.event['description'] ??
                              'Join us for this exciting event! More details will be provided after you RSVP.',
                          style: TextStyle(
                            color: Colors.grey[800],
                            height: 1.5,
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Price information with safe boolean handling
                        Row(
                          children: [
                            Icon(
                              isFree ? Icons.money_off : Icons.attach_money,
                              color: isFree ? Colors.green : Colors.orange,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isFree
                                  ? 'Free Event'
                                  : 'Paid Event: ${widget.event['price'] ?? "Price not specified"}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isFree ? Colors.green : Colors.orange,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 32),

                        // RSVP button - Link to RSVPScreen
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: () async {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => RSVPScreen(
                                    event: widget.event,
                                    community: {
                                      'name': widget.event['organizer']
                                    },
                                  ),
                                ),
                              );

                              if (result != null) {
                                // Handle the RSVP response
                                final status = result['status'];
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'You\'ve ${status == 'Going' ? 'joined' : status == 'Maybe' ? 'marked maybe for' : 'declined'} this event!'),
                                    backgroundColor: status == 'Going'
                                        ? Colors.green
                                        : status == 'Maybe'
                                            ? Colors.amber
                                            : Colors.red,
                                  ),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  Theme.of(context).colorScheme.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              'RSVP to This Event',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),

                        // Add Mark as Done button
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: OutlinedButton.icon(
                            onPressed: _showCompletionDialog,
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text(
                              'Mark as Done',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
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
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ],
    );
  }

  // Add this method to build the map widget
  Widget _buildLocationMap() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(
          'Location',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: _eventLocation,
                zoom: 14,
              ),
              markers: _markers,
              onMapCreated: (GoogleMapController controller) {
                _mapController = controller;
              },
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
              zoomControlsEnabled: true,
            ),
          ),
        ),
      ],
    );
  }

  // Update event tags with safer field access
  Widget _buildEventTags() {
    final Map<String, dynamic> eventTags = {
      'Game Format': widget.event['gameFormat'] ??
          widget.event['game_format'] ??
          'Standard',
      'Access': widget.event['activityAccess'] ??
          widget.event['activity_access'] ??
          'Public',
      'Skill Level': widget.event['skillLevel'] ??
          widget.event['skill_level'] ??
          'All levels',
      'Activity Type': widget.event['activityType'] ??
          widget.event['activity_type'] ??
          'Casual',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Event Details',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: eventTags.entries.map((entry) {
            return Chip(
              avatar: _getIconForTag(entry.key),
              label: Text('${entry.key}: ${entry.value}'),
              backgroundColor:
                  Theme.of(context).colorScheme.surfaceContainerHighest,
              labelStyle: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              visualDensity: VisualDensity.compact,
            );
          }).toList(),
        ),
      ],
    );
  }

  // Helper method to get icons for each tag type
  Widget _getIconForTag(String tagKey) {
    switch (tagKey) {
      case 'Game Format':
        return Icon(Icons.sports,
            size: 16, color: Theme.of(context).colorScheme.primary);
      case 'Access':
        return Icon(Icons.lock_open,
            size: 16, color: Theme.of(context).colorScheme.primary);
      case 'Skill Level':
        return Icon(Icons.star,
            size: 16, color: Theme.of(context).colorScheme.primary);
      case 'Activity Type':
        return Icon(Icons.category,
            size: 16, color: Theme.of(context).colorScheme.primary);
      default:
        return Icon(Icons.info_outline,
            size: 16, color: Theme.of(context).colorScheme.primary);
    }
  }

  // Share functionality
  void _shareEvent() {
    final eventDate = DateTime.parse(widget.event['date']);
    final formattedDate = DateFormat('EEEE, MMMM d, y').format(eventDate);
    final formattedTime = DateFormat('h:mm a').format(eventDate);

    final message = 'Join me at ${widget.event['name']}!\n\n'
        '🗓️ $formattedDate at $formattedTime\n'
        '📍 ${widget.event['location']}\n'
        '🏆 ${widget.event['category']}\n'
        '👥 Organized by ${widget.event['organizer']}\n\n'
        'Don\'t miss out! RSVP now.';

    Share.share(message, subject: 'Invitation to ${widget.event['name']}');
  }
}
