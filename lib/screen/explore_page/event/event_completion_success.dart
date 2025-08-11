import 'package:flutter/material.dart';
import 'package:sport_community_finder/screen/profile_page/past_event.dart';
import 'package:sport_community_finder/services/notification_service.dart';

class EventCompletionSuccessScreen extends StatefulWidget {
  final Map<String, dynamic> event;
  final String userRole;
  final String result;

  const EventCompletionSuccessScreen({
    Key? key,
    required this.event,
    required this.userRole,
    required this.result,
  }) : super(key: key);

  @override
  State<EventCompletionSuccessScreen> createState() =>
      _EventCompletionSuccessScreenState();
}

class _EventCompletionSuccessScreenState
    extends State<EventCompletionSuccessScreen> {
  final NotificationService _notificationService = NotificationService();

  @override
  void initState() {
    super.initState();
    _showCompletionNotification();
  }

  // Show a local notification when the completion screen appears
  Future<void> _showCompletionNotification() async {
    try {
      await _notificationService.showNotification(
        id: int.parse(widget.event['id'].hashCode.toString().substring(0, 5)),
        title: 'Event Completed',
        body: 'You\'ve marked "${widget.event['name']}" as completed!',
        payload: 'event_completed_${widget.event['id']}',
      );
    } catch (e) {
      debugPrint('Error showing completion notification: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Simple success icon
              Container(
                height: 150,
                width: 150,
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 100,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Event Completed!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32.0),
                child: Text(
                  'You\'ve successfully added "${widget.event['name']}" to your past events.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[700],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              _buildDetailRow('Role', widget.userRole),
              _buildDetailRow('Result', widget.result),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context)
                      .pop(true); // Return true to indicate success
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
                child: const Text('Back to Event'),
              ),
              TextButton(
                onPressed: () {
                  // Navigate to profile past events
                  Navigator.of(context).pop(true);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => PastEventDetailScreen(
                        event: widget.event,
                        onEventUpdated: (updatedEvent) {
                          // Handle the updated event here
                        },
                      ),
                    ),
                  );
                },
                child: const Text('View in Past Events'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 8.0),
      child: Row(
        children: [
          Text(
            '$label:',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}
