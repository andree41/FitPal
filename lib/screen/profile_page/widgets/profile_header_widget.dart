import 'package:flutter/material.dart';

class ProfileHeaderWidget extends StatelessWidget {
  final Map<String, dynamic> userData;
  final int communityCount;
  final int followersCount;
  final int eventCount; // Add event count parameter
  final Function()? onFollowersPressed;

  const ProfileHeaderWidget({
    super.key,
    required this.userData,
    required this.communityCount,
    this.followersCount = 0,
    this.eventCount = 0, // Add default value
    this.onFollowersPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Hero(
            tag: 'profileImage',
            child: CircleAvatar(
              radius: 50,
              backgroundImage: NetworkImage(userData['image']),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            userData['name'],
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            userData['role'],
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: onFollowersPressed,
                child: _buildStatColumn(
                    context, followersCount.toString(), 'Followers'),
              ),
              Container(
                  height: 40,
                  width: 1,
                  color: Colors.grey[300],
                  margin: const EdgeInsets.symmetric(horizontal: 20)),
              _buildStatColumn(context, eventCount.toString(),
                  'Past Events'), // Change label to "Past Events"
              Container(
                  height: 40,
                  width: 1,
                  color: Colors.grey[300],
                  margin: const EdgeInsets.symmetric(horizontal: 20)),
              _buildStatColumn(
                  context, communityCount.toString(), 'Communities'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(BuildContext context, String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}
