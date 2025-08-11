// lib/screen/profile_page/past_event.dart
import 'package:flutter/material.dart';
import 'package:sport_community_finder/services/past_events_service.dart';
import 'package:sport_community_finder/services/reviews_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PastEventDetailScreen extends StatefulWidget {
  final Map<String, dynamic> event;
  final Function(Map<String, dynamic>) onEventUpdated;

  const PastEventDetailScreen({
    super.key,
    required this.event,
    required this.onEventUpdated,
  });

  @override
  State<PastEventDetailScreen> createState() => _PastEventDetailScreenState();
}

class _PastEventDetailScreenState extends State<PastEventDetailScreen> {
  final PastEventsService _pastEventsService = PastEventsService();
  final ReviewsService _reviewsService = ReviewsService();
  final SupabaseClient _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _participants = [];
  bool _hasReviewedAll = false;
  bool _isLoading = true;
  bool _isDeleting = false;

  // Store review IDs for update/delete operations
  final Map<String, String> _reviewIds = {};
  // Add state variable for anonymity preferences
  final Map<String, bool> _anonymousReviews = {};

  @override
  void initState() {
    super.initState();
    _loadParticipants();
  }

  Future<void> _loadParticipants() async {
    setState(() => _isLoading = true);

    try {
      final String? originalEventId = widget.event['originalEventId'];
      final String currentUserId = _supabase.auth.currentUser?.id ?? '';

      if (originalEventId != null) {
        debugPrint('📌 Loading participants for event ID: $originalEventId');

        // First verify the event exists
        final eventResponse = await _supabase
            .from('events')
            .select('id, name, created_by')
            .eq('id', originalEventId)
            .maybeSingle();

        if (eventResponse == null) {
          debugPrint('❌ Event not found');
          _participants = _createMockParticipants();

          return;
        }

        // Get participants with better error handling
        try {
          final eventParticipantsResponse =
              await _supabase.from('event_participants').select('''
                id, 
                status,
                registered_at,
                user_id,
                profiles:user_id(id, full_name, username, avatar_url)

              ''').eq('event_id', originalEventId);

          debugPrint(
              'Participants response: ${eventParticipantsResponse.toString()}');

          if (eventParticipantsResponse is List &&
              eventParticipantsResponse.isNotEmpty) {
            _participants = eventParticipantsResponse.map((participant) {
              final profile = participant['profiles'] as Map<String, dynamic>?;

              return {
                'id': participant['user_id'] ?? '',
                'name':
                    profile?['full_name'] ?? profile?['username'] ?? 'Unknown',
                'avatar':
                    profile?['avatar_url'] ?? 'https://via.placeholder.com/100',
                'role': participant['status'] ?? 'Participant',
                'rating': null,
                'review': null,
                'anonymousReview': false,
              };
            }).toList();

            // Add event creator if not already in participants
            final creatorId = eventResponse['created_by'];
            if (creatorId != null &&
                !_participants.any((p) => p['id'] == creatorId)) {
              final creatorProfile = await _supabase
                  .from('profiles')
                  .select('id, full_name, username, avatar_url')
                  .eq('id', creatorId)
                  .maybeSingle();
              if (creatorProfile != null) {
                _participants.add({
                  'id': creatorId,
                  'name': creatorProfile['full_name'] ??
                      creatorProfile['username'] ??
                      'Organizer',
                  'avatar': creatorProfile['avatar_url'] ??
                      'https://via.placeholder.com/100',
                  'role': 'Organizer',
                  'rating': null,
                  'review': null,
                  'anonymousReview': false,
                });
              }
            }
          } else {
            debugPrint('⚠️ No participants found, using mock data');
            _participants = _createMockParticipants();
          }
        } catch (e) {
          debugPrint('❌ Error loading participants: $e');
          if (e.toString().contains('permission denied')) {
            debugPrint('⚠️ Missing RLS permissions for event_participants');
          }

          _participants = _createMockParticipants();
        }
      } else {
        debugPrint('⚠️ No originalEventId provided');
        _participants = _createMockParticipants();
      }

      // Load existing reviews
      await _loadExistingReviews(originalEventId ?? '', currentUserId);
    } catch (e) {
      debugPrint('❌ Error in _loadParticipants: $e');

      _participants = _createMockParticipants();
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadExistingReviews(
      String eventId, String currentUserId) async {
    try {
      if (currentUserId.isEmpty || eventId.isEmpty) {
        debugPrint('⚠️ Missing userId or eventId for loading reviews');
        return;
      }

      debugPrint(
          '🔍 Loading reviews for user $currentUserId and event $eventId');

      // Get all reviews made by current user for this event
      final reviewsResponse = await _supabase
          .from('reviews')
          .select('*')
          .eq('reviewer_id', currentUserId)
          .eq('event_id', eventId);

      debugPrint('📊 Found ${reviewsResponse.length} reviews');

      if (reviewsResponse is List && reviewsResponse.isNotEmpty) {
        // Map reviews to participants
        for (var review in reviewsResponse) {
          final targetId = review['target_id']?.toString() ?? '';
          final reviewId = review['id']?.toString() ?? '';

          if (targetId.isEmpty) {
            debugPrint('⚠️ Review is missing target_id field: $review');
            continue;
          }

          // Store the review ID for later use
          _reviewIds[targetId] = reviewId;

          debugPrint('🔍 Looking for participant with ID: $targetId');
          final participantIndex =
              _participants.indexWhere((p) => p['id'].toString() == targetId);

          if (participantIndex >= 0) {
            debugPrint('✅ Match found, applying review to participant');
            // Update participant with review data
            _participants[participantIndex]['rating'] = review['rating'];
            _participants[participantIndex]['review'] = review['review_text'];
            _participants[participantIndex]['anonymousReview'] =
                review['anonymous'] ?? false;

            // Update anonymity preference
            _anonymousReviews[targetId] = review['anonymous'] ?? false;
          } else {
            debugPrint(
                '⚠️ No matching participant found for target ID: $targetId');
          }
        }

        // Check if all participants are reviewed
        _checkReviewStatus();
      }
    } catch (e) {
      debugPrint('❌ Error loading existing reviews: $e');
    }
  }

  // Create mock participants based on event category - just as fallback
  List<Map<String, dynamic>> _createMockParticipants() {
    final String category = widget.event['category'] as String? ?? 'General';

    // Role depends on the sport/activity
    String roleTitle = 'Participant';
    if (category == 'Basketball') {
      roleTitle = 'Player';
    } else if (category == 'Running') {
      roleTitle = 'Runner';
    } else if (category == 'Tennis') {
      roleTitle = 'Player';
    }

    // Generate mock participants with warning that these are not real
    return [
      {
        'id': 'mock_1',
        'name': 'Michael Chen (Sample)',
        'avatar': 'https://via.placeholder.com/100?text=Sample',
        'role': roleTitle,
        'rating': null,
        'review': null,
        'mock': true,
      },
      {
        'id': 'mock_2',
        'name': 'Sarah Wilson (Sample)',
        'avatar': 'https://via.placeholder.com/100?text=Sample',
        'role': roleTitle,
        'rating': null,
        'review': null,
        'mock': true,
      },
      {
        'id': 'mock_3',
        'name': 'David Brown (Sample)',
        'avatar': 'https://via.placeholder.com/100?text=Sample',
        'role': 'Organizer',
        'rating': null,
        'review': null,
        'mock': true,
      },
    ];
  }

  // Update the event in Supabase when ratings/reviews change
  Future<void> _updateEventInSupabase(Map<String, dynamic> updatedEvent) async {
    try {
      final eventId = widget.event['id'];
      final originalEventId = widget.event['originalEventId'];
      final String currentUserId = _supabase.auth.currentUser?.id ?? '';

      if (eventId != null) {
        // First save the participant data to the past_event record
        updatedEvent['participants'] = _participants.map((p) {
          // Only keep necessary fields to avoid storing too much data
          return {
            'id': p['id'],
            'name': p['name'],
            'avatar': p['avatar'],
            'role': p['role'],
            'rating': p['rating'],
            'review': p['review'],
            'anonymousReview': _anonymousReviews[p['id']] ?? false,
          };
        }).toList();

        // Update the past_events record
        await _pastEventsService.updatePastEvent(eventId, updatedEvent);

        // Now update individual reviews in the reviews table if original event exists
        if (originalEventId != null && currentUserId.isNotEmpty) {
          await _updateReviewsInDatabase(originalEventId, currentUserId);
        }
      }
    } catch (e) {
      debugPrint('Error updating past event and reviews: $e');
    }
  }

  // Handle updating reviews in the database
  Future<void> _updateReviewsInDatabase(
      String eventId, String currentUserId) async {
    for (var participant in _participants) {
      // Skip mock participants
      if (participant['mock'] == true) continue;

      final String participantId = participant['id']?.toString() ?? '';
      final int? rating = participant['rating'] as int?;
      final String review = participant['review'] as String? ?? '';
      final bool isAnonymous = _anonymousReviews[participantId] ?? false;

      // Only process if there's a participant ID and it's not mock data
      if (participantId.isNotEmpty && !participantId.startsWith('mock_')) {
        // Check if we have a review ID for this participant
        final String? reviewId = _reviewIds[participantId];

        if (rating != null) {
          // We have a rating - either create or update
          if (reviewId != null && reviewId.isNotEmpty) {
            // Update existing review
            debugPrint(
                '📝 Updating review $reviewId for participant $participantId');
            await _reviewsService.updateReview(
              reviewId: reviewId,
              rating: rating,
              reviewText: review,
              isAnonymous: isAnonymous,
            );
          } else {
            // Create new review
            debugPrint('➕ Creating new review for participant $participantId');
            final newReview = await _reviewsService.createReview(
              targetId: participantId,
              eventId: eventId,
              rating: rating,
              reviewText: review,
              isAnonymous: isAnonymous,
              eventName: widget.event['name'],
            );

            // Store the new review ID
            if (newReview != null) {
              _reviewIds[participantId] = newReview['id'];
            }
          }
        } else if (reviewId != null && reviewId.isNotEmpty) {
          // Rating is null but review ID exists - delete the review
          debugPrint(
              '🗑️ Deleting review $reviewId for participant $participantId');
          await _reviewsService.deleteReview(reviewId);
          _reviewIds.remove(participantId);
        }
      }
    }
  }

  // Check if all participants have been reviewed
  void _checkReviewStatus() {
    bool allReviewed = true;
    for (var participant in _participants) {
      if (participant['rating'] == null) {
        allReviewed = false;
        break;
      }
    }

    setState(() {
      _hasReviewedAll = allReviewed;
    });
  }

  // Show delete past event confirmation dialog
  void _showDeleteEventDialog() {
    final hasReviews = _participants.any((p) => p['rating'] != null);

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Event Record'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Are you sure you want to delete this past event record? '
                'This action cannot be undone.',
              ),
              const SizedBox(height: 12),
              if (hasReviews)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          color: Colors.orange.shade700, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Your reviews for this event will also be deleted.',
                          style: TextStyle(color: Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL'),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              onPressed: () {
                Navigator.pop(context);
                _deletePastEvent();
              },
              child: const Text('DELETE'),
            ),
          ],
        );
      },
    );
  }

  // Delete past event function
  Future<void> _deletePastEvent() async {
    final String eventId = widget.event['id'];
    if (eventId == null || eventId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: Event ID is missing')),
      );
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      final success = await _pastEventsService.deletePastEvent(eventId);

      if (success) {
        // Return to previous screen with deletion notification
        if (!mounted) return;
        Navigator.pop(context, {'deleted': true, 'eventId': eventId});

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Event deleted from your history'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to delete event. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isDeleting = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isDeleting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Event Reviews')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_isDeleting) {
      return Scaffold(
        appBar: AppBar(title: const Text('Event Reviews')),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Deleting event...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Event Reviews'),
        actions: [
          if (_hasReviewedAll)
            IconButton(
              icon: const Icon(Icons.check_circle, color: Colors.green),
              onPressed: () {},
              tooltip: 'All members reviewed',
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _showDeleteEventDialog,
            tooltip: 'Delete event record',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Event header/banner
            _buildEventHeader(),

            // Event details
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Event info section
                  _buildEventInfo(),

                  const SizedBox(height: 24),

                  // Participants section title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Event Participants',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      // Counter showing how many reviewed
                      Text(
                        '${_participants.where((p) => p['rating'] != null).length}/${_participants.length} reviewed',
                        style: TextStyle(
                          color:
                              _hasReviewedAll ? Colors.green : Colors.grey[600],
                          fontWeight: _hasReviewedAll
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Participants list to review
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _participants.length,
                    itemBuilder: (context, index) {
                      final participant = _participants[index];
                      return _buildParticipantCard(participant);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Event header with image
  Widget _buildEventHeader() {
    return Stack(
      children: [
        // Event image
        Image.network(
          widget.event['image'] ??
              'https://via.placeholder.com/400x200?text=Event',
          height: 180,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            height: 180,
            color: Colors.grey[300],
            child: Icon(Icons.image, size: 80, color: Colors.grey[500]),
          ),
        ),

        // Gradient overlay for better text visibility
        Positioned.fill(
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

        // Event name and date
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.event['name'] ?? 'Event Name',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.event['date'] ?? 'Date not specified',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),

        // Category badge
        Positioned(
          top: 16,
          left: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              widget.event['category'] ?? 'General',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),

        // Review status badge
        Positioned(
          top: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _hasReviewedAll ? Colors.green : Colors.orange,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _hasReviewedAll ? Icons.check_circle : Icons.pending_actions,
                  color: Colors.white,
                  size: 14,
                ),
                const SizedBox(width: 4),
                Text(
                  _hasReviewedAll ? 'Completed' : 'Pending Reviews',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Event info section
  Widget _buildEventInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Your role and result
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.person, color: Colors.grey[600], size: 16),
                const SizedBox(width: 4),
                Text(
                  'Your Role: ',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                Text(
                  widget.event['role'] ?? 'Participant',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                widget.event['result'] ?? 'No result',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Location
        Row(
          children: [
            Icon(Icons.location_on, color: Colors.grey[600], size: 16),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                widget.event['location'] ?? 'Location not specified',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
          ],
        ),

        // Divider
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Divider(color: Colors.grey[300]),
        ),

        // Description
        if (widget.event['description'] != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Event Description',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.event['description'],
                style: const TextStyle(
                  height: 1.5,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Divider(color: Colors.grey[300]),
              ),
            ],
          ),
      ],
    );
  }

  // Add delete confirmation dialog
  void _showDeleteConfirmation(Map<String, dynamic> participant) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Review?'),
          content: Text(
              'Are you sure you want to delete your review for ${participant['name']}? This cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL'),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              onPressed: () {
                _deleteReview(participant);
                Navigator.pop(context);
              },
              child: const Text('DELETE'),
            ),
          ],
        );
      },
    );
  }

  // Delete review functionality
  void _deleteReview(Map<String, dynamic> participant) async {
    final String participantId = participant['id']?.toString() ?? '';
    final String? reviewId = _reviewIds[participantId];

    setState(() {
      // Remove rating and review
      participant['rating'] = null;
      participant['review'] = null;

      // Remove anonymity setting
      _anonymousReviews[participantId] = false;

      // Update the review status
      _checkReviewStatus();
    });

    // Delete from database if we have a review ID
    if (reviewId != null && reviewId.isNotEmpty) {
      await _reviewsService.deleteReview(reviewId);
      _reviewIds.remove(participantId);
    }

    // Update the parent widget
    final updatedEvent = Map<String, dynamic>.from(widget.event);
    updatedEvent['participants'] = _participants;
    updatedEvent['completedReviews'] = _hasReviewedAll;

    // Update in Supabase
    await _updateEventInSupabase(updatedEvent);

    widget.onEventUpdated(updatedEvent);

    // Show confirmation
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Review for ${participant['name']} has been deleted'),
        backgroundColor: Colors.red,
      ),
    );
  }

  // Show rating dialog
  void _showRatingDialog(Map<String, dynamic> participant) {
    // Current rating (or 0 if none)
    int tempRating = participant['rating'] ?? 0;
    // Current review text (or empty if none)
    final TextEditingController reviewController = TextEditingController(
      text: participant['review'] ?? '',
    );

    // Get participant ID
    final String participantId = participant['id']?.toString() ?? '';

    // Get current anonymity setting
    bool isAnonymous = _anonymousReviews[participantId] ?? false;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Column(
                children: [
                  Text('Rate ${participant['name']}'),
                  Text(
                    participant['role'] ?? 'Participant',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Star rating selector
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        return IconButton(
                          icon: Icon(
                            index < tempRating ? Icons.star : Icons.star_border,
                            color: Colors.amber,
                          ),
                          onPressed: () {
                            setState(() {
                              tempRating = index + 1;
                            });
                          },
                        );
                      }),
                    ),
                    const SizedBox(height: 16),

                    // Review text field
                    TextField(
                      controller: reviewController,
                      decoration: const InputDecoration(
                        labelText: 'Review (Optional)',
                        hintText:
                            'Share your experience with this participant...',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                      maxLines: 4,
                    ),

                    const SizedBox(height: 16),

                    // Anonymity option
                    CheckboxListTile(
                      title: const Text('Submit anonymously'),
                      subtitle: const Text(
                          'Your name will not be shown with this review'),
                      value: isAnonymous,
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (value) {
                        setState(() {
                          isAnonymous = value ?? false;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                // Cancel button
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('CANCEL'),
                ),

                // Submit button
                TextButton(
                  onPressed: tempRating > 0
                      ? () async {
                          // Update participant data with new rating, review and anonymity setting
                          this.setState(() {
                            participant['rating'] = tempRating;
                            participant['review'] = reviewController.text;
                            _anonymousReviews[participantId] = isAnonymous;
                            participant['anonymousReview'] = isAnonymous;

                            // Update review status
                            _checkReviewStatus();
                          });

                          // Update event with new review data
                          final updatedEvent =
                              Map<String, dynamic>.from(widget.event);
                          updatedEvent['participants'] = _participants;
                          updatedEvent['completedReviews'] = _hasReviewedAll;

                          // Update in Supabase
                          await _updateEventInSupabase(updatedEvent);

                          widget.onEventUpdated(updatedEvent);

                          Navigator.pop(context);
                        }
                      : null,
                  child: const Text('SUBMIT'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Participant card with potential mock warning
  Widget _buildParticipantCard(Map<String, dynamic> participant) {
    final bool hasRated = participant['rating'] != null;
    final String participantId = participant['id']?.toString() ?? '';
    final bool isAnonymous = _anonymousReviews[participantId] ?? false;
    final bool isMock = participant['mock'] == true;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: hasRated
              ? Colors.green.shade200
              : isMock
                  ? Colors.grey.shade400
                  : Colors.grey.shade300,
          width: hasRated ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mock data warning if applicable
            if (isMock)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.amber.shade100,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        size: 16, color: Colors.amber.shade800),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sample data - actual event participants could not be loaded',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.amber.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Participant info row
            Row(
              children: [
                // Avatar
                CircleAvatar(
                  radius: 24,
                  backgroundImage: NetworkImage(
                    participant['avatar'] ??
                        'https://via.placeholder.com/100?text=User',
                  ),
                  backgroundColor: Colors.grey[200],
                  onBackgroundImageError: (_, __) {},
                ),
                const SizedBox(width: 16),

                // Name and role
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        participant['name'] ?? 'Unknown',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        participant['role'] ?? 'Participant',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),

                // Rating status
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color:
                        hasRated ? Colors.green.shade50 : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: hasRated
                          ? Colors.green.shade300
                          : Colors.orange.shade300,
                    ),
                  ),
                  child: Text(
                    hasRated ? 'Reviewed' : 'Rate Now',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: hasRated
                          ? Colors.green.shade700
                          : Colors.orange.shade700,
                    ),
                  ),
                ),
              ],
            ),

            // Rating and review - if already rated
            if (hasRated)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  // Star rating display
                  Row(
                    children: [
                      ...List.generate(5, (index) {
                        return Icon(
                          index < (participant['rating'] ?? 0)
                              ? Icons.star
                              : Icons.star_border,
                          color: Colors.amber,
                          size: 20,
                        );
                      }),
                      const SizedBox(width: 8),
                      Text(
                        '${participant['rating']}/5',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Review text
                  if (participant['review'] != null &&
                      participant['review'].toString().isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Your Review:',
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 14,
                                ),
                              ),
                              if (isAnonymous)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade200,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.visibility_off,
                                          size: 12, color: Colors.grey[700]),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Anonymous',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(participant['review']),
                        ],
                      ),
                    ),

                  // Edit and delete buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.edit, size: 16),
                        label: const Text('Edit'),
                        onPressed: () => _showRatingDialog(participant),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.delete_outline,
                            size: 16, color: Colors.red),
                        label: const Text('Delete',
                            style: TextStyle(color: Colors.red)),
                        onPressed: () => _showDeleteConfirmation(participant),
                      ),
                    ],
                  ),
                ],
              )
            // Rate button - if not rated yet
            else
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _showRatingDialog(participant),
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Theme.of(context).primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('RATE & REVIEW'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
