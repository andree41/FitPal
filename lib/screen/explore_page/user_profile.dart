// lib/screen/user_profile.dart
import 'package:flutter/material.dart';
import 'package:sport_community_finder/screen/home_page/chat_page/chat.dart';
import 'package:sport_community_finder/screen/explore_page/community/community_detail.dart';
import 'package:sport_community_finder/services/supabase_client.dart';
import 'package:sport_community_finder/services/sports_interests_service.dart';
import 'package:timeago/timeago.dart' as timeago;

class UserProfileScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const UserProfileScreen({super.key, required this.user});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isFollowing = false;
  bool _isLoading = true;

  // Data from database
  List<Map<String, dynamic>> _communities = [];
  List<Map<String, dynamic>> _reviews = [];
  List<Map<String, dynamic>> _posts = [];
  List<Map<String, dynamic>> _sportsInterests = [];

  // Rating statistics
  double _averageRating = 0.0;
  int _reviewCount = 0;
  Map<int, int> _ratingDistribution = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};

  // Sports interests service
  final _sportsInterestsService = SportsInterestsService();

  // Add follower counts
  int _followersCount = 0;
  int _followingCount = 0;

  @override
  void initState() {
    super.initState();
    // Update to 3 tabs instead of 4 (Activity, Profile, Communities)
    _tabController = TabController(length: 3, vsync: this);
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);

    try {
      // Check if current user is following this user
      final following = await SupabaseClient.isFollowing(widget.user['id']);

      // Get follower and following counts
      final followersCount =
          await SupabaseClient.getFollowersCount(widget.user['id']);
      final followingCount =
          await SupabaseClient.getFollowingCount(widget.user['id']);

      // Fetch user communities
      final communities =
          await SupabaseClient.getUserCommunities(widget.user['id']);

      // Fetch user reviews with new method
      final reviews = await SupabaseClient.getUserReviews(widget.user['id']);

      // Fetch user rating statistics
      final ratingStats =
          await SupabaseClient.getUserRatingStats(widget.user['id']);
      final averageRating = ratingStats['average'] as double? ?? 0.0;
      final reviewCount = ratingStats['count'] as int? ?? 0;
      final ratingDistribution =
          ratingStats['distribution'] as Map<dynamic, dynamic>? ??
              {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};

      // Fetch user sports interests
      final sportsInterests =
          await SupabaseClient.getUserSportsInterests(widget.user['id']);
      debugPrint(
          '🎾 Fetched ${sportsInterests.length} sports interests for user ${widget.user['id']}');

      // Debug the user ID we're trying to fetch posts for
      debugPrint(
          '🔍 Attempting to fetch posts for user ID: ${widget.user['id']}');

      // Fetch user posts using the userId from widget.user
      final posts = await SupabaseClient.getUserPosts(widget.user['id']);

      debugPrint(
          '📊 Fetched ${posts.length} posts for user ${widget.user['id']}');
      debugPrint(
          '📊 Fetched ${reviews.length} reviews for user ${widget.user['id']}');

      // Process posts to add like and comment counts
      for (final post in posts) {
        post['likes'] = await SupabaseClient.getPostLikes(post['id']);
        post['comments'] = await SupabaseClient.getPostComments(post['id']);

        // Format time ago if not already set by the service
        if (post['time_ago'] == null && post['created_at'] != null) {
          final DateTime createdAt = DateTime.parse(post['created_at']);
          post['timeAgo'] = timeago.format(createdAt);
        } else {
          post['timeAgo'] = post['time_ago'];
        }

        // Debug post data
        debugPrint('📝 Post ${post['id']} - Caption: ${post['caption']}');
        if (post['images'] != null) {
          debugPrint('🖼️ Post ${post['id']} has images: ${post['images']}');
        }
      }

      // Update state
      if (mounted) {
        setState(() {
          _isFollowing = following;
          _followersCount = followersCount;
          _followingCount = followingCount;
          _communities = communities;
          _reviews = reviews;
          _posts = posts;
          _averageRating = averageRating;
          _reviewCount = reviewCount;
          _ratingDistribution = Map<int, int>.from(ratingDistribution);
          _sportsInterests = sportsInterests;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('❌ Error loading user data: $e');
      if (mounted) {
        setState(() => _isLoading = false);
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
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : NestedScrollView(
                headerSliverBuilder: (context, innerBoxIsScrolled) {
                  return [
                    SliverAppBar(
                      expandedHeight:
                          320, // Increased height to accommodate stats
                      pinned: true,
                      flexibleSpace: FlexibleSpaceBar(
                        background:
                            _buildProfileHeader(_averageRating, _reviewCount),
                      ),
                    ),
                    SliverPersistentHeader(
                      delegate: _SliverAppBarDelegate(
                        TabBar(
                          controller: _tabController,
                          labelColor: Theme.of(context).colorScheme.primary,
                          unselectedLabelColor: Colors.grey,
                          indicatorColor: Theme.of(context).colorScheme.primary,
                          tabs: const [
                            Tab(text: 'Activity'),
                            Tab(text: 'Profile'),
                            Tab(text: 'Communities'),
                          ],
                        ),
                      ),
                      pinned: true,
                    ),
                  ];
                },
                body: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildActivityTab(),
                    _buildProfileTab(), // Combined tab for sports & reviews
                    _buildCommunitiesTab(),
                  ],
                ),
              ));
  }

  Widget _buildProfileHeader(double averageRating, int totalReviews) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Theme.of(context).colorScheme.primary.withAlpha(204),
            Theme.of(context).colorScheme.primary.withAlpha(153),
          ],
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            // Profile image
            CircleAvatar(
              radius: 45,
              backgroundImage: NetworkImage(widget.user['avatar_url'] ??
                  widget.user['image'] ??
                  'https://via.placeholder.com/150'),
              backgroundColor: Colors.grey.shade300,
              child: (widget.user['avatar_url'] == null &&
                      widget.user['image'] == null)
                  ? Text(
                      widget.user['name']?.toString().isNotEmpty == true
                          ? widget.user['name']
                              .toString()
                              .substring(0, 1)
                              .toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 12),

            // User name and role
            Text(
              widget.user['name'],
              style: const TextStyle(
                fontSize: 22, // Slightly smaller
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              widget.user['role'],
              style: const TextStyle(
                fontSize: 14, // Slightly smaller
                color: Colors.white70,
              ),
            ),

            // Add follower/following counts - more compact
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildStat(_followersCount, 'Followers'),
                  Container(
                    height: 16,
                    width: 1,
                    color: Colors.white.withOpacity(0.3),
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  _buildStat(_followingCount, 'Following'),
                ],
              ),
            ),

            // Rating - more compact
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildRatingStars(averageRating),
                const SizedBox(width: 8),
                Text(
                  '${averageRating.toStringAsFixed(1)} ($totalReviews)',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Message button
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      // Use the proper ChatScreen.openChatWithUser method instead of direct navigation
                      ChatScreen.openChatWithUser(
                        context,
                        widget.user['id'],
                        userName: widget.user['name'],
                        userAvatar: widget.user['image'],
                      );
                    },
                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                    label: const Text('Message'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Theme.of(context).colorScheme.primary,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Follow button
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isLoading ||
                            SupabaseClient.currentUserId == widget.user['id']
                        ? null // Disable when loading or viewing own profile
                        : _toggleFollow,
                    icon: _isLoading
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Icon(
                            _isFollowing
                                ? Icons.person_remove
                                : Icons.person_add,
                            size: 18),
                    label: Text(_isFollowing ? 'Following' : 'Follow'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor:
                          _isFollowing ? Colors.white.withAlpha(60) : null,
                      side: const BorderSide(color: Colors.white),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to build followers/following stat
  Widget _buildStat(int count, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          count.toString(),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withOpacity(0.8),
          ),
        )
      ],
    );
  }

  Widget _buildRatingStars(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        if (index < rating.floor()) {
          return const Icon(Icons.star, color: Colors.amber, size: 16);
        } else if (index < rating.ceil() && index > rating.floor()) {
          return const Icon(Icons.star_half, color: Colors.amber, size: 16);
        } else {
          return const Icon(Icons.star_border, color: Colors.amber, size: 16);
        }
      }),
    );
  }

  Widget _buildActivityTab() {
    if (_posts.isEmpty) {
      return const Center(
        child: Text('No posts yet'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Posts header
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Posts',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${_posts.length} posts',
                style: TextStyle(
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),

        // Posts list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _posts.length,
            itemBuilder: (context, index) {
              final post = _posts[index];
              return _buildPostItem(post);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPostItem(Map<String, dynamic> post) {
    debugPrint('🖼️ Building post item: ${post['id']}');

    // First try to get media from post_media relation
    List<dynamic> mediaUrls = [];

    // Debug the post structure to understand what fields are available
    debugPrint('📊 Post structure keys: ${post.keys.toList()}');

    // Check for images in different possible locations
    if (post['post_media'] != null) {
      final mediaList = post['post_media'] as List<dynamic>;
      mediaUrls = mediaList.map((media) => media['media_url']).toList();
      debugPrint('📷 Found media in post_media relation: $mediaUrls');
    } else if (post['images'] != null) {
      // Parse images field which could be a List or an array in PostgreSQL
      if (post['images'] is List) {
        mediaUrls = post['images'] as List<dynamic>;
      } else if (post['images'] is String) {
        // Handle PostgreSQL array format which may come as a string
        final imagesString = post['images'] as String;
        if (imagesString.startsWith('{') && imagesString.endsWith('}')) {
          // Parse PostgreSQL array format: {url1,url2,url3}
          final content = imagesString.substring(1, imagesString.length - 1);
          mediaUrls = content.split(',').map((e) => e.trim()).toList();
        }
      }
      debugPrint('📷 Found media in images field: $mediaUrls');
    }

    // If still no images, try other fields or use a placeholder
    if (mediaUrls.isEmpty) {
      debugPrint('⚠️ No media found for post ${post['id']}');
      // You could set a placeholder here if needed
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 24),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Post header with user info
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Get avatar URL from profiles relation or user field
                CircleAvatar(
                  radius: 18,
                  backgroundImage: NetworkImage(
                    post['profiles'] != null
                        ? post['profiles']['avatar_url'] ?? widget.user['image']
                        : widget.user['image'],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Get username from profiles relation or widget user
                    Text(
                      post['profiles'] != null
                          ? post['profiles']['full_name'] ??
                              post['profiles']['username'] ??
                              widget.user['name']
                          : widget.user['name'],
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    if (post['location'] != null &&
                        post['location'].toString().isNotEmpty)
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 12,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            post['location'].toString(),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  post['timeAgo'] ?? post['time_ago'] ?? '',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),

          // Post image/video
          if (mediaUrls.isNotEmpty)
            Image.network(
              mediaUrls[0].toString(),
              width: double.infinity,
              height: 300,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                debugPrint('❌ Failed to load image: $error');
                return Container(
                  height: 300,
                  color: Colors.grey[300],
                  child: const Center(
                    child: Icon(Icons.broken_image, size: 50),
                  ),
                );
              },
            ),

          // Post actions (like, comment, share)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _buildActionButton(
                  icon: Icons.favorite_border,
                  label: '${post['likes'] ?? 0}',
                  onPressed: () {},
                ),
                const SizedBox(width: 16),
                _buildActionButton(
                  icon: Icons.chat_bubble_outline,
                  label: '${post['comments'] ?? 0}',
                  onPressed: () {},
                ),
                const SizedBox(width: 16),
                _buildActionButton(
                  icon: Icons.share,
                  label: 'Share',
                  onPressed: () {},
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.bookmark_border),
                  onPressed: () {},
                ),
              ],
            ),
          ),

          // Caption
          if (post['caption'] != null && post['caption'].toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              child: Text(post['caption'].toString()),
            ),
        ],
      ),
    );
  }

  // Add the missing _buildActionButton method
  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 4),
          Text(label),
        ],
      ),
    );
  }

  Widget _buildProfileTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Bio section if available
        if (widget.user['bio'] != null &&
            widget.user['bio'].toString().isNotEmpty)
          _buildBioSection(),

        // Sports Interests section
        if (_sportsInterests.isNotEmpty) ...[
          _buildSectionHeader('Sports Interests'),
          ..._sportsInterests
              .map((sport) => _buildSportInterestCard(sport))
              .toList(),
        ] else ...[
          _buildEmptySectionMessage('No sports interests added'),
        ],

        const SizedBox(height: 24),

        // Reviews section
        _buildSectionHeader('Ratings & Reviews'),
        if (_reviews.isNotEmpty) ...[
          // Summary of reviews
          _buildReviewSummary(),

          const SizedBox(height: 16),

          // Reviews list
          ...List.generate(_reviews.length, (index) {
            final review = _reviews[index];
            return Column(
              children: [
                _buildReviewItem(review),
                if (index < _reviews.length - 1) const Divider(height: 32),
              ],
            );
          }),
        ] else ...[
          _buildEmptySectionMessage('No reviews yet'),
        ],
      ],
    );
  }

  Widget _buildBioSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('About'),
        const SizedBox(height: 8),
        Text(
          widget.user['bio'].toString(),
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[800],
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Expanded(child: SizedBox()),
          Container(
            height: 4,
            width: 40,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySectionMessage(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.info_outline,
              size: 48,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewSummary() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Rating bars - Use the rating distribution from database
        for (int i = 5; i >= 1; i--)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Text(
                  '$i',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Icon(Icons.star, color: Colors.amber, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _reviewCount > 0
                          ? (_ratingDistribution[i] ?? 0) / _reviewCount
                          : 0,
                      backgroundColor: Colors.grey[200],
                      color: Theme.of(context).colorScheme.primary,
                      minHeight: 8,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${_ratingDistribution[i] ?? 0}',
                  style: TextStyle(
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildReviewItem(Map<String, dynamic> review) {
    // Handle null reviewer info gracefully
    final reviewerName = review['reviewer_name'] ?? 'Anonymous';
    final reviewerImage =
        review['reviewer_image'] ?? 'https://via.placeholder.com/40';

    // Handle event data either from nested relation or direct fields
    String eventName = '';
    if (review['events'] != null) {
      eventName = (review['events'] as Map)['name'] ?? '';
    } else {
      eventName = review['event_name'] ?? 'Unnamed Event';
    }

    // Extract review text - might be in review_text or comment field
    final reviewText = review['review_text'] ?? review['comment'] ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundImage: NetworkImage(reviewerImage),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reviewerName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '$eventName • ${_formatDate(review['created_at'])}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            _buildRatingStars(
              (review['rating'] as num? ?? 0).toDouble(),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(reviewText),
      ],
    );
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return '';
    final date = DateTime.parse(dateString);
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _buildCommunitiesTab() {
    if (_communities.isEmpty) {
      return const Center(
        child: Text('Not a member of any communities yet'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _communities.length,
      itemBuilder: (context, index) {
        final communityMember = _communities[index];
        // The community data may be in different formats depending on the query structure
        final Map<String, dynamic> community =
            communityMember.containsKey('communities')
                ? communityMember['communities'] as Map<String, dynamic>
                : communityMember;
        final role = communityMember['role'] as String? ?? 'Member';

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Community image
              SizedBox(
                height: 100,
                width: double.infinity,
                child: Image.network(
                  community['image_url'] ?? 'https://via.placeholder.com/400',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          community['name'] as String? ?? 'Community',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getRoleColor(role).withAlpha(26),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            role,
                            style: TextStyle(
                              color: _getRoleColor(role),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        // Get complete community data from community object
                        final communityData = {
                          'id': community['id'],
                          'name': community['name'],
                          'image': community['image_url'] ?? community['image'],
                          'category': community['category'] ?? 'Sports Club',
                          'description': community['description'] ?? '',
                          'location': community['location'] ?? '',
                          'members': community['members']?.toString() ??
                              community['member_count']?.toString() ??
                              '0',
                          'rating': community['rating']?.toString() ?? '0.0',
                          'distance': community['distance'] != null
                              ? community['distance'].toString()
                              : '0.0',
                          'requiresApproval':
                              community['requires_approval'] ?? false,
                          // Include additional community fields needed by community detail screen
                          'user_id': community['user_id'],
                          'created_at': community['created_at'],
                          'updated_at': community['updated_at'],
                          'is_private': community['is_private'] ?? false,
                          'allows_events': community['allows_events'] ?? true,
                          'rules': community['rules'],
                        };

                        debugPrint(
                            'Navigating to community detail with data: $communityData');

                        // Navigate to community detail screen
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CommunityDetailScreen(
                              community: communityData,
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 40),
                      ),
                      child: const Text('View Community'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSportInterestCard(Map<String, dynamic> sport) {
    // Get skill level and representation
    final skillLevel = sport['skill_level'] as String? ?? 'Beginner';
    final representation = sport['representation'] as String? ?? 'No';
    final description = sport['description'] as String? ?? '';

    // Get the sport name and icon
    final sportName = sport['sport_name'] as String? ?? 'Unknown Sport';
    final iconName = sport['icon_name'] as String? ?? 'sports_soccer';

    // Map icon name to Flutter Icons
    IconData sportIcon;
    switch (iconName) {
      case 'sports_soccer':
        sportIcon = Icons.sports_soccer;
        break;
      case 'sports_basketball':
        sportIcon = Icons.sports_basketball;
        break;
      case 'sports_tennis':
        sportIcon = Icons.sports_tennis;
        break;
      case 'sports_volleyball':
        sportIcon = Icons.sports_volleyball;
        break;
      case 'sports_cricket':
        sportIcon = Icons.sports_cricket;
        break;
      case 'sports_football':
        sportIcon = Icons.sports_football;
        break;
      case 'sports_baseball':
        sportIcon = Icons.sports_baseball;
        break;
      case 'sports_hockey':
        sportIcon = Icons.sports_hockey;
        break;
      case 'sports_golf':
        sportIcon = Icons.sports_golf;
        break;
      default:
        sportIcon = Icons.sports;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Sport icon
                Container(
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Icon(
                    sportIcon,
                    size: 32,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 16),

                // Sport name and skill level
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sportName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _buildSportBadge(skillLevel),
                          const SizedBox(width: 8),
                          if (representation != 'No')
                            _buildRepresentationBadge(representation),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Description if available
            if (description.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 14,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSportBadge(String skillLevel) {
    Color badgeColor;
    IconData badgeIcon;

    switch (skillLevel) {
      case 'Beginner':
        badgeColor = Colors.green.shade700;
        badgeIcon = Icons.star_border;
        break;
      case 'Intermediate':
        badgeColor = Colors.blue.shade700;
        badgeIcon = Icons.star_half;
        break;
      case 'Advanced':
        badgeColor = Colors.purple.shade700;
        badgeIcon = Icons.star;
        break;
      case 'Amateur':
        badgeColor = Colors.orange.shade800;
        badgeIcon = Icons.workspace_premium;
        break;
      default:
        badgeColor = Colors.grey.shade700;
        badgeIcon = Icons.sports;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: badgeColor.withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            badgeIcon,
            size: 12,
            color: badgeColor,
          ),
          const SizedBox(width: 4),
          Text(
            skillLevel,
            style: TextStyle(
              color: badgeColor,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRepresentationBadge(String representation) {
    Color badgeColor;
    IconData badgeIcon;

    switch (representation) {
      case 'School':
        badgeColor = Colors.teal.shade700;
        badgeIcon = Icons.school;
        break;
      case 'Region':
        badgeColor = Colors.deepOrange.shade700;
        badgeIcon = Icons.location_city;
        break;
      case 'National':
        badgeColor = Colors.red.shade700;
        badgeIcon = Icons.flag;
        break;
      default:
        badgeColor = Colors.grey.shade700;
        badgeIcon = Icons.public;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: badgeColor.withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            badgeIcon,
            size: 12,
            color: badgeColor,
          ),
          const SizedBox(width: 4),
          Text(
            representation,
            style: TextStyle(
              color: badgeColor,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleFollow() async {
    // Immediately disable the button to prevent double-tapping
    setState(() {
      _isLoading = true;
    });

    try {
      final userId = SupabaseClient.currentUserId;
      if (userId == null) {
        throw Exception('You need to be logged in to follow users');
      }

      // Safety check - prevent following self
      if (userId == widget.user['id']) {
        throw Exception('You cannot follow yourself');
      }

      debugPrint('🔄 Current follow status: $_isFollowing');
      debugPrint(
          '🔄 Toggling follow for user ${widget.user['id']} by user $userId');

      // Call Supabase client to toggle follow
      await SupabaseClient.toggleFollowUser(widget.user['id'], _isFollowing);

      // Update followers count locally
      final newCount = _isFollowing ? _followersCount - 1 : _followersCount + 1;

      debugPrint('✅ Toggle successful - updating UI');

      // Update local state after successful toggle
      if (mounted) {
        setState(() {
          _isFollowing = !_isFollowing;
          _followersCount = newCount;
          _isLoading = false;
        });

        // Show success message
        final message = _isFollowing
            ? 'Now following ${widget.user['name']}'
            : 'Unfollowed ${widget.user['name']}';

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Error toggling follow status: $e');

      // Reset loading state
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        // Show error with proper message based on error type
        String errorMessage = 'Failed to update follow status';

        if (e.toString().contains('no authenticated user')) {
          errorMessage = 'You need to be logged in to follow users';
        } else if (e.toString().contains('follow yourself')) {
          errorMessage = 'You cannot follow yourself';
        } else {
          errorMessage = 'Error: ${e.toString()}';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: 'Dismiss',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      }

      // For debugging, reload the state to ensure UI is in sync with the database
      _loadUserData();
    }
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'Organizer':
        return Colors.redAccent;
      case 'Co-Organizer':
        return Colors.deepOrangeAccent;
      case 'Member':
        return Theme.of(context).colorScheme.primary;
      default:
        return Colors.grey;
    }
  }
}

// Helper class for tab bar
class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _SliverAppBarDelegate(this.tabBar);

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: tabBar,
    );
  }

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    return false;
  }
}
