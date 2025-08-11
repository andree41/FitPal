import 'package:flutter/material.dart';
import 'package:sport_community_finder/services/supabase_client.dart';
import 'package:sport_community_finder/screen/explore_page/user_profile.dart';

class FollowersListScreen extends StatefulWidget {
  final String userId;

  const FollowersListScreen({
    super.key,
    required this.userId,
  });

  @override
  State<FollowersListScreen> createState() => _FollowersListScreenState();
}

class _FollowersListScreenState extends State<FollowersListScreen> {
  bool _isLoading = false;
  List<Map<String, dynamic>> _followers = [];

  @override
  void initState() {
    super.initState();
    _loadFollowers();
  }

  Future<void> _loadFollowers() async {
    setState(() => _isLoading = true);
    try {
      final followers = await SupabaseClient.getFollowers();
      setState(() {
        _followers = followers;
      });
    } catch (e) {
      debugPrint('Error loading followers: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading followers: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Followers'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _followers.isEmpty
              ? const Center(child: Text('No followers yet'))
              : ListView.builder(
                  itemCount: _followers.length,
                  itemBuilder: (context, index) {
                    final follower = _followers[index];
                    final followerData = follower['follower'] ?? {};
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: NetworkImage(
                          followerData['avatar_url'] ??
                              'https://i.pravatar.cc/150?img=32',
                        ),
                      ),
                      title: Text(followerData['name'] ?? 'Unknown User'),
                      subtitle: Text(followerData['bio'] ?? 'No bio available'),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => UserProfileScreen(
                              user: followerData,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
    );
  }
}
