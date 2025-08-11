//lib/screen/rsvp.dart
import 'package:flutter/material.dart';
import 'package:sport_community_finder/services/notification_service.dart';
import 'package:sport_community_finder/services/rsvp_service.dart';

class RSVPScreen extends StatefulWidget {
  final Map<String, dynamic> event;
  final Map<String, dynamic> community;

  const RSVPScreen({
    super.key,
    required this.event,
    required this.community,
  });

  @override
  State<RSVPScreen> createState() => _RSVPScreenState();
}

class _RSVPScreenState extends State<RSVPScreen> {
  // RSVP status
  String _rsvpStatus = 'Going'; // 'Going', 'Maybe', 'Not Going'

  // Additional attendees
  int _additionalGuests = 0;

  // Notifications
  bool _notifyMe = true;

  // Notes
  final TextEditingController _noteController = TextEditingController();

  // Event requirements response
  String _skillLevel = 'Intermediate'; // Beginner, Intermediate, Advanced
  String _gameFormat = 'Casual'; // Casual, Competitive, Training, Tournament
  int _age = 30;
  String _gender = 'Prefer not to say'; // Male, Female, Prefer not to say
  bool _haveEquipment = true;
  bool _acceptWeatherPolicy = true;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Calculate spots left
    final int spotsLeft = widget.event['capacity'] - widget.event['attendees'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('RSVP to Event'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Event header
            _buildEventHeader(),

            // Attendance info
            _buildAttendanceInfo(spotsLeft),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // RSVP options
                  const Text(
                    'Will you attend this event?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildRSVPOptions(),

                  const SizedBox(height: 24),

                  // Additional guests
                  _buildGuestsSelector(),

                  const SizedBox(height: 24),

                  // Requirements section - only show if Going or Maybe
                  if (_rsvpStatus != 'Not Going') _buildRequirementsSection(),

                  const SizedBox(height: 24),

                  // Notes
                  const Text(
                    'Note to Organizer (Optional)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _noteController,
                    decoration: InputDecoration(
                      hintText: 'Any special requests or information...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    maxLines: 3,
                  ),

                  const SizedBox(height: 16),

                  // Notifications
                  SwitchListTile(
                    title: const Text('Send me notifications'),
                    subtitle: const Text('Get reminders about this event'),
                    value: _notifyMe,
                    onChanged: (value) {
                      setState(() {
                        _notifyMe = value;
                      });
                    },
                    contentPadding: EdgeInsets.zero,
                  ),

                  const SizedBox(height: 24),

                  // Submit button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _canSubmit() ? _submitRSVP : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _getStatusColor(_rsvpStatus),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        _rsvpStatus == 'Going'
                            ? 'Confirm Attendance'
                            : _rsvpStatus == 'Maybe'
                                ? 'Maybe Attending'
                                : 'Not Attending',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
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
            child: const Icon(Icons.image_not_supported, size: 50),
          ),
        ),

        // Gradient overlay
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

        // Event info
        Positioned(
          bottom: 16,
          left: 16,
          right: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.event['name'],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.event['date'],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Organized by ${widget.community['name']}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAttendanceInfo(int spotsLeft) {
    final double attendancePercent =
        widget.event['attendees'] / widget.event['capacity'];

    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey[100],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${widget.event['attendees']} attending',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                '$spotsLeft ${spotsLeft == 1 ? 'spot' : 'spots'} left',
                style: TextStyle(
                  color: spotsLeft < 5 ? Colors.red : Colors.grey[700],
                  fontWeight:
                      spotsLeft < 5 ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: attendancePercent,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(
              attendancePercent > 0.8
                  ? Colors.redAccent
                  : Theme.of(context).primaryColor,
            ),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }

  Widget _buildRSVPOptions() {
    return Row(
      children: [
        _buildRSVPOption('Going', Icons.check_circle),
        const SizedBox(width: 8),
        _buildRSVPOption('Maybe', Icons.help),
        const SizedBox(width: 8),
        _buildRSVPOption('Not Going', Icons.cancel),
      ],
    );
  }

  Widget _buildRSVPOption(String status, IconData icon) {
    final bool isSelected = _rsvpStatus == status;
    final Color color = _getStatusColor(status);

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _rsvpStatus = status;
          });
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.1) : Colors.grey[200],
            border: Border.all(
              color: isSelected ? color : Colors.grey[300]!,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isSelected ? color : Colors.grey,
                size: 24,
              ),
              const SizedBox(height: 8),
              Text(
                status,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? color : Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGuestsSelector() {
    final bool isEnabled = _rsvpStatus != 'Not Going';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Additional Guests',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(8),
            color: isEnabled ? null : Colors.grey[100],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Number of guests'),
              Row(
                children: [
                  IconButton(
                    onPressed: (!isEnabled || _additionalGuests <= 0)
                        ? null
                        : () {
                            setState(() {
                              _additionalGuests--;
                            });
                          },
                    icon: const Icon(Icons.remove_circle_outline),
                    color: (!isEnabled || _additionalGuests <= 0)
                        ? Colors.grey[400]
                        : Theme.of(context).primaryColor,
                  ),
                  Text(
                    _additionalGuests.toString(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: !isEnabled
                        ? null
                        : () {
                            setState(() {
                              _additionalGuests++;
                            });
                          },
                    icon: const Icon(Icons.add_circle_outline),
                    color: !isEnabled
                        ? Colors.grey[400]
                        : Theme.of(context).primaryColor,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRequirementsSection() {
    // Only show if event has advanced settings
    final bool hasAdvancedSettings = widget.event['skillLevel'] != null ||
        widget.event['gameFormat'] != null ||
        widget.event['minAge'] != null ||
        widget.event['maxAge'] != null ||
        widget.event['genderRestriction'] != null ||
        widget.event['equipmentRequired'] == true ||
        widget.event['weatherDependent'] == true;

    if (!hasAdvancedSettings) return const SizedBox.shrink();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[300]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Event Requirements',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
            const Divider(height: 24),

            // Skill level
            if (widget.event['skillLevel'] != null &&
                widget.event['skillLevel'] != 'All Levels')
              _buildSkillLevelSelector(),

            // Game format
            if (widget.event['gameFormat'] != null &&
                widget.event['gameFormat'] != 'Casual')
              _buildGameFormatSelector(),

            // Age input
            if (widget.event['minAge'] != null ||
                widget.event['maxAge'] != null)
              _buildAgeInput(),

            // Gender selection
            if (widget.event['genderRestriction'] != null &&
                widget.event['genderRestriction'] != 'Open')
              _buildGenderSelector(),

            // Equipment
            if (widget.event['equipmentRequired'] == true)
              _buildEquipmentConfirmation(),

            // Weather policy
            if (widget.event['weatherDependent'] == true)
              _buildWeatherPolicyConfirmation(),

            // Requirement status
            if (!_meetsRequirements() && _rsvpStatus == 'Going')
              Container(
                margin: const EdgeInsets.only(top: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red[300]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber, color: Colors.red[700]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Please ensure you meet all event requirements',
                        style: TextStyle(color: Colors.red[700]),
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

  Widget _buildSkillLevelSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Skill Level',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Event requires: ${widget.event['skillLevel']}',
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: ['Beginner', 'Intermediate', 'Advanced'].map((level) {
            final bool isSelected = _skillLevel == level;
            return ChoiceChip(
              label: Text(level),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _skillLevel = level;
                  });
                }
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildGameFormatSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Game Format',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Event format: ${widget.event['gameFormat']}',
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children:
              ['Casual', 'Competitive', 'Training', 'Tournament'].map((format) {
            final bool isSelected = _gameFormat == format;
            return ChoiceChip(
              label: Text(format),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _gameFormat = format;
                  });
                }
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildAgeInput() {
    final String ageRequirement = _formatAgeRequirement();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Age',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Requirement: $ageRequirement',
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                initialValue: _age.toString(),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Your Age',
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  setState(() {
                    _age = int.tryParse(value) ?? 0;
                  });
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildGenderSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Gender',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Requirement: ${widget.event['genderRestriction']}',
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: ['Male', 'Female', 'Prefer not to say'].map((gender) {
            final bool isSelected = _gender == gender;
            return ChoiceChip(
              label: Text(gender),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _gender = gender;
                  });
                }
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildEquipmentConfirmation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Equipment',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (widget.event['equipmentList'] != null &&
            (widget.event['equipmentList'] as List).isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Required Equipment:'),
                const SizedBox(height: 8),
                ...(widget.event['equipmentList'] as List)
                    .map((item) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              const Icon(Icons.check, size: 16),
                              const SizedBox(width: 8),
                              Text(item),
                            ],
                          ),
                        )),
              ],
            ),
          ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('I have all required equipment'),
          value: _haveEquipment,
          onChanged: (value) {
            setState(() {
              _haveEquipment = value;
            });
          },
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildWeatherPolicyConfirmation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Weather Policy',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'This event may be canceled or rescheduled due to weather conditions. You will be notified if this happens.',
          ),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('I understand the weather policy'),
          value: _acceptWeatherPolicy,
          onChanged: (value) {
            setState(() {
              _acceptWeatherPolicy = value;
            });
          },
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  // Format age requirement text
  String _formatAgeRequirement() {
    final int? minAge = widget.event['minAge'];
    final int? maxAge = widget.event['maxAge'];

    if (minAge != null && minAge > 0 && maxAge != null && maxAge > 0) {
      return 'Ages $minAge to $maxAge';
    } else if (minAge != null && minAge > 0) {
      return 'Age $minAge+';
    } else if (maxAge != null && maxAge > 0) {
      return 'Up to age $maxAge';
    } else {
      return 'No age restriction';
    }
  }

  // Check if user meets requirements for Going
  bool _meetsRequirements() {
    if (_rsvpStatus != 'Going') return true;

    // Check skill level
    if (widget.event['skillLevel'] == 'Advanced' && _skillLevel != 'Advanced') {
      return false;
    }
    if (widget.event['skillLevel'] == 'Intermediate' &&
        _skillLevel == 'Beginner') {
      return false;
    }

    // Check age restrictions
    if (widget.event['minAge'] != null && _age < widget.event['minAge']) {
      return false;
    }
    if (widget.event['maxAge'] != null && _age > widget.event['maxAge']) {
      return false;
    }

    // Check gender restriction
    if (widget.event['genderRestriction'] == 'Men Only' &&
        _gender == 'Female') {
      return false;
    }
    if (widget.event['genderRestriction'] == 'Women Only' &&
        _gender == 'Male') {
      return false;
    }

    // Check equipment
    if (widget.event['equipmentRequired'] == true && !_haveEquipment) {
      return false;
    }

    // Check weather policy acknowledgment
    if (widget.event['weatherDependent'] == true && !_acceptWeatherPolicy) {
      return false;
    }

    return true;
  }

  // Check if user can submit RSVP
  bool _canSubmit() {
    if (_rsvpStatus == 'Not Going') return true;

    // Check if event is full
    final int totalAttendees =
        widget.event['attendees'] + _additionalGuests + 1;
    if (totalAttendees > widget.event['capacity'] && _rsvpStatus == 'Going') {
      return false;
    }

    // For 'Going', check requirements
    if (_rsvpStatus == 'Going' && !_meetsRequirements()) {
      return false;
    }

    return true;
  }

  // Submit RSVP
  Future<void> _submitRSVP() async {
    final rsvpService = RsvpService();
    final notificationService = NotificationService();

    try {
      final result = await rsvpService.sendRsvp(
        eventId: widget.event['id'],
        status: _rsvpStatus,
        additionalGuests: _additionalGuests,
        notes: _noteController.text,
        notifyMe: _notifyMe,
        skillLevel: _skillLevel,
        gameFormat: _gameFormat,
        age: _age,
        gender: _gender,
        haveEquipment: _haveEquipment,
        acceptWeatherPolicy: _acceptWeatherPolicy,
      );

      if (result) {
        // Show success notification if enabled
        if (_notifyMe) {
          await notificationService.showNotification(
            id: widget.event['id'].hashCode,
            title: 'RSVP Confirmed',
            body: 'You have successfully RSVP\'d to ${widget.event['name']}',
            payload: 'event_${widget.event['id']}',
          );
        }

        // Schedule event reminder if going
        if (_rsvpStatus == 'Going') {
          final eventDate = DateTime.parse(widget.event['date']);
          await notificationService.scheduleEventReminder(
            eventId: widget.event['id'].hashCode,
            eventName: widget.event['name'],
            eventDateTime: eventDate,
            minutesBefore: 60, // 1 hour before
          );
        }

        if (mounted) {
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit RSVP: $e')),
        );
      }
    }
  }

  // Get color based on RSVP status
  Color _getStatusColor(String status) {
    switch (status) {
      case 'Going':
        return Colors.green;
      case 'Maybe':
        return Colors.amber;
      case 'Not Going':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }
}
