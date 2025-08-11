import 'package:flutter/material.dart';
import 'package:sport_community_finder/screen/profile_page/past_event.dart';
import 'package:sport_community_finder/screen/profile_page/widgets/communities_list_widget.dart';
import 'package:sport_community_finder/screen/profile_page/widgets/past_events_widget.dart';
import 'package:sport_community_finder/screen/profile_page/widgets/sport_interest.dart';

// Make sure the import above includes both the SportInterestCard and showSportSelectionDialog

class ProfileTabContentWidget extends StatelessWidget {
  final Map<String, dynamic> userData;
  final List<Map<String, dynamic>> userSports;
  final List<Map<String, dynamic>> myCommunities;
  final List<Map<String, dynamic>> pastEvents;
  final Function(Map<String, dynamic>) onSportEdit;
  final Function(List<Map<String, dynamic>>) onSportsUpdated;
  final Function() loadJoinedCommunities;
  final Function(Map<String, dynamic>) navigateToEditProfile;

  const ProfileTabContentWidget({
    super.key,
    required this.userData,
    required this.userSports,
    required this.myCommunities,
    required this.pastEvents,
    required this.onSportEdit,
    required this.onSportsUpdated,
    required this.loadJoinedCommunities,
    required this.navigateToEditProfile,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'About Me',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => navigateToEditProfile(userData),
                tooltip: 'Edit Profile',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            userData['bio'],
            style: const TextStyle(
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 32),
          _buildSportsInterestsSection(context),
          const SizedBox(height: 32),
          const Text(
            'Account Info',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildAccountInfo(),
          const SizedBox(height: 32),
          CommunitiesListWidget(
              myCommunities: myCommunities,
              loadJoinedCommunities: loadJoinedCommunities),
          const SizedBox(height: 32),
          if (pastEvents.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Past Events',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: pastEvents.length,
                    itemBuilder: (context, index) {
                      final event = pastEvents[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PastEventDetailScreen(
                                  event: event,
                                  onEventUpdated: (updatedEvent) {
                                    // Handle event updates if needed
                                  },
                                ),
                              ),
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
                                  event['image'] ??
                                      'https://via.placeholder.com/400x200?text=Event',
                                  height: 120,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(
                                    height: 120,
                                    color: Colors.grey[300],
                                    child: Center(
                                      child: Icon(
                                        Icons.image,
                                        color: Colors.grey[500],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      event['name'] ?? 'Unnamed Event',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.calendar_today,
                                          size: 16,
                                          color: Colors.grey[600],
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          event['date'] ?? 'No date',
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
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
                                            event['location'] ?? 'No location',
                                            style: TextStyle(
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Theme.of(context)
                                                .primaryColor
                                                .withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            event['category'] ?? 'General',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                  .primaryColor,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.grey[200],
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            event['role'] ?? 'Participant',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.grey[700],
                                            ),
                                          ),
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
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text(
                    'No Past Events',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You haven\'t participated in any events yet. Join events to see them here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSportsInterestsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Sports Interests',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            // Replace with a simple icon button
            IconButton(
              onPressed: () {
                showAddSportDialog(context, userSports, onSportsUpdated);
              },
              icon: const Icon(Icons.add_circle),
              tooltip: 'Add Sport',
              iconSize: 28,
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ),
        const SizedBox(height: 16),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount:
              userSports.where((sport) => sport['selected'] == true).length,
          itemBuilder: (context, index) {
            final selectedSports =
                userSports.where((sport) => sport['selected'] == true).toList();
            return SportInterestCard(
              sport: selectedSports[index],
              onEdit: onSportEdit,
            );
          },
        ),
      ],
    );
  }

  Widget _buildAccountInfo() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildInfoRow(Icons.email_outlined, 'Email', userData['email']),
            const Divider(),
            _buildInfoRow(Icons.phone_outlined, 'Phone', userData['phone']),
            const Divider(),
            _buildInfoRow(
                Icons.location_on_outlined, 'Location', userData['location']),
            const Divider(),
            _buildInfoRow(Icons.calendar_today_outlined, 'Member Since',
                userData['memberSince']),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey[600], size: 22),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
