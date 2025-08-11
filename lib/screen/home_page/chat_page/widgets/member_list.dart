import 'package:flutter/material.dart';
import 'package:sport_community_finder/screen/home_page/chat_page/chat.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sport_community_finder/screen/explore_page/user_profile.dart';

class MemberList extends StatelessWidget {
  final List<Map<String, dynamic>> members;

  const MemberList({super.key, required this.members});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Group Members (${members.length})'),
      ),
      body: members.isEmpty
          ? Center(child: Text('No members found'))
          : ListView.builder(
              itemCount: members.length,
              itemBuilder: (context, index) {
                final member = members[index];
                final isCurrentUser = member['id'] ==
                    Supabase.instance.client.auth.currentUser?.id;

                return ListTile(
                  leading: CircleAvatar(
                    backgroundImage: NetworkImage(
                        member['image'] ?? 'https://via.placeholder.com/150'),
                  ),
                  title: Text(
                    member['name'] ?? 'Unknown Member',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color:
                          isCurrentUser ? Theme.of(context).primaryColor : null,
                    ),
                  ),
                  subtitle: Text(member['role'] ?? 'Member'),
                  trailing: !isCurrentUser
                      ? IconButton(
                          icon: Icon(Icons.chat),
                          onPressed: () =>
                              _startChatWithMember(context, member),
                          tooltip: 'Start private chat',
                        )
                      : null,
                  onTap: () => _viewUserProfile(context, member),
                );
              },
            ),
    );
  }

  // Start a 1-on-1 chat with a group member
  void _startChatWithMember(BuildContext context, Map<String, dynamic> member) {
    // Extract and verify the user ID
    final userId = member['id'];
    if (userId == null || userId.toString().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Cannot start chat: Invalid member ID'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    print('Starting chat with member ID: $userId (from group chat)');

    // Use the central navigation method
    ChatScreen.openChatWithUser(
      context,
      userId,
      userName: member['name'] ?? 'User',
      userAvatar: member['image'] ?? 'https://via.placeholder.com/150',
    );
  }

  // View user profile
  void _viewUserProfile(BuildContext context, Map<String, dynamic> member) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserProfileScreen(
          user: {
            'id': member['id'],
            'name': member['name'],
            'image': member['image'],
            'role': member['bio'] ?? 'Sports Enthusiast',
          },
        ),
      ),
    );
  }
}
