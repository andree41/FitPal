import 'package:flutter/material.dart';
import 'package:sport_community_finder/models/post_model.dart';
import 'package:sport_community_finder/services/feed_service.dart';
import 'package:sport_community_finder/screen/social_feed_page/create_feed.dart';
import 'package:sport_community_finder/screen/social_feed_page/edit_feed.dart';
import 'package:sport_community_finder/screen/social_feed_page/saved_posts_screen.dart';
import 'package:sport_community_finder/screen/social_feed_page/comments_screen.dart';
import 'package:sport_community_finder/screen/explore_page/user_profile.dart'; // Add this import
import 'package:supabase_flutter/supabase_flutter.dart';

class SocialFeedScreen extends StatefulWidget {
  const SocialFeedScreen({super.key});

  @override
  _SocialFeedScreenState createState() => _SocialFeedScreenState();
}

class _SocialFeedScreenState extends State<SocialFeedScreen> {
  final FeedService _feedService = FeedService();
  List<Post> _posts = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  final _supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 500), () {
      _loadPosts();
    });
  }

  Future<void> _loadPosts() async {
    debugPrint('🔄 Loading posts...');

    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final user = _supabase.auth.currentUser;
      debugPrint('👤 Current user: ${user?.id ?? 'Not logged in'}');

      final posts = await _feedService.getFeedPosts();
      debugPrint('📱 Retrieved ${posts.length} posts for display');

      if (mounted) {
        setState(() {
          _posts = posts;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('❌ Error loading posts: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMessage = e.toString();
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load posts: ${e.toString()}'),
            duration: Duration(seconds: 3),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: _loadPosts,
            ),
          ),
        );
      }
    }
  }

  Future<void> _navigateToCreatePost() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to create a post')),
      );
      return;
    }

    final result = await Navigator.push<Post>(
      context,
      MaterialPageRoute(
        builder: (context) => CreateFeedScreen(userId: user.id),
      ),
    );

    if (result != null) {
      final Post? newPost = await _feedService.createPost(
        type: result.type,
        caption: result.caption,
        images: result.images,
        videoThumbnail: result.videoThumbnail,
        videoDuration: result.videoDuration,
        location: result.location,
        tags: result.tags,
      );

      if (newPost != null) {
        setState(() {
          _posts.insert(0, newPost);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Post created successfully!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to create post')),
        );
      }
    }
  }

  void _navigateToSavedPosts() {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to view saved posts')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SavedPostsScreen(),
      ),
    );
  }

  Future<void> _handleLike(int index) async {
    final post = _posts[index];
    final success = await _feedService.toggleLike(post);

    if (success) {
      setState(() {
        _posts[index] = post.copyWith(
          isLiked: !post.isLiked,
          likes: post.isLiked ? post.likes - 1 : post.likes + 1,
        );
      });
    }
  }

  Future<void> _handleSave(int index) async {
    final post = _posts[index];
    final success = await _feedService.toggleSave(post);

    if (success) {
      setState(() {
        _posts[index] = post.copyWith(
          isSaved: !post.isSaved,
        );
      });
    }
  }

  Future<void> _showPostOptions(Post post, int index) async {
    final currentUser = _supabase.auth.currentUser;
    final isOwner = currentUser != null && currentUser.id == post.userId;

    await showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.link),
            title: const Text('Copy Link'),
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Link copied to clipboard')),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.report_outlined),
            title: const Text('Report'),
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Report option selected')),
              );
            },
          ),
          if (isOwner) ...[
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(context);
                _navigateToEditPost(post, index);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Delete', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _confirmDeletePost(post, index);
              },
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _navigateToEditPost(Post post, int index) async {
    final result = await Navigator.push<Post>(
      context,
      MaterialPageRoute(
        builder: (context) => EditFeedScreen(post: post),
      ),
    );

    if (result != null) {
      final updatedPost = await _feedService.updatePost(
        postId: post.id,
        caption: result.caption,
        location: result.location,
        tags: result.tags,
      );

      if (updatedPost != null) {
        setState(() {
          _posts[index] = updatedPost;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Post updated successfully!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update post')),
        );
      }
    }
  }

  Future<void> _confirmDeletePost(Post post, int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Post?'),
        content: const Text(
            'This will permanently delete your post and cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('DELETE', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await _feedService.deletePost(post.id);

      if (success) {
        setState(() {
          _posts.removeAt(index);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Post deleted successfully')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete post')),
        );
      }
    }
  }

  void _navigateToComments(Post post, int index) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CommentsScreen(post: post),
      ),
    );

    // Always refresh the post to ensure we have the latest comment count
    _refreshPostAtIndex(index);
  }

  Future<void> _refreshPostAtIndex(int index) async {
    try {
      debugPrint('🔄 Refreshing post at index $index');
      // Get the latest data for this specific post
      final updatedPost = await _feedService.getPostById(_posts[index].id);
      if (updatedPost != null && mounted) {
        debugPrint('📊 Updated comment count: ${updatedPost.comments}');
        setState(() {
          _posts[index] = updatedPost;
        });
      }
    } catch (e) {
      debugPrint('❌ Error refreshing post: $e');
    }
  }

  Future<void> _showSearchModal() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => const UserSearchModal(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: const Text(
          'Social Feed',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.black),
            onPressed: _showSearchModal,
            tooltip: 'Search users',
          ),
          IconButton(
            icon: const Icon(Icons.bookmark_border, color: Colors.black),
            onPressed: _navigateToSavedPosts,
            tooltip: 'Saved posts',
          ),
          IconButton(
            icon: const Icon(Icons.add_box_outlined, color: Colors.black),
            onPressed: _navigateToCreatePost,
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.black),
            onPressed: _loadPosts,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text("Loading posts...")
          ],
        ),
      );
    }

    if (_hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error loading posts',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(_errorMessage, style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadPosts,
              child: Text('Try Again'),
            ),
          ],
        ),
      );
    }

    if (_posts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.photo_library_outlined,
                size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'No posts yet',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Be the first to share a moment',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _navigateToCreatePost,
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text('Create Post'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _loadPosts,
              child: Text('Refresh'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPosts,
      child: ListView.builder(
        itemCount: _posts.length,
        itemBuilder: (context, index) {
          final post = _posts[index];
          return _buildPostCard(post, index);
        },
      ),
    );
  }

  Widget _buildPostCard(Post post, int index) {
    final currentUser = _supabase.auth.currentUser;
    final isOwner = currentUser != null && currentUser.id == post.userId;
    bool hasValidImages = post.images.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundImage: NetworkImage(post.userAvatar),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            post.username,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        post.location,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.more_vert),
                  onPressed: () => _showPostOptions(post, index),
                ),
              ],
            ),
          ),
          GestureDetector(
            onDoubleTap: () {
              _handleLike(index);
            },
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                hasValidImages
                    ? (post.type == 'carousel'
                        ? _buildCarouselImages(post.images)
                        : Image.network(
                            post.images[0],
                            width: double.infinity,
                            height: 400,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              debugPrint('🖼️ Error loading image: $error');
                              return Container(
                                width: double.infinity,
                                height: 400,
                                color: Colors.grey[300],
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.broken_image,
                                          size: 48, color: Colors.grey[600]),
                                      Text('Image not available',
                                          style: TextStyle(
                                              color: Colors.grey[600])),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ))
                    : Container(
                        width: double.infinity,
                        height: 400,
                        color: Colors.grey[300],
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.broken_image,
                                  size: 48, color: Colors.grey[600]),
                              Text('Image not available',
                                  style: TextStyle(color: Colors.grey[600])),
                            ],
                          ),
                        ),
                      ),
                if (post.type == 'video' &&
                    post.videoThumbnail != null &&
                    post.videoDuration != null)
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.play_arrow,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            post.videoDuration!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (post.type == 'carousel')
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.photo_library,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${post.images.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                _buildActionButton(
                  icon: post.isLiked ? Icons.favorite : Icons.favorite_border,
                  color: post.isLiked ? Colors.red : Colors.black,
                  count: post.likes,
                  onPressed: () => _handleLike(index),
                ),
                _buildActionButton(
                  icon: Icons.chat_bubble_outline,
                  color: Colors.black,
                  count: post.comments,
                  onPressed: () => _navigateToComments(post, index),
                ),
                _buildActionButton(
                  icon: Icons.send,
                  count: null,
                  onPressed: () {
                    // Share post
                  },
                ),
                const Spacer(),
                _buildActionButton(
                  icon: post.isSaved ? Icons.bookmark : Icons.bookmark_border,
                  color: post.isSaved
                      ? Theme.of(context).primaryColor
                      : Colors.black,
                  count: null,
                  onPressed: () => _handleSave(index),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: DefaultTextStyle.of(context).style,
                    children: [
                      TextSpan(
                        text: '${post.username} ',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextSpan(text: post.caption),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    // Show full caption
                  },
                  child: Text(
                    'more',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: post.tags.map((tag) {
                return GestureDetector(
                  onTap: () {
                    // Show tag posts
                  },
                  child: Text(
                    '#$tag',
                    style: TextStyle(
                      color: Theme.of(context).primaryColor,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Text(
                  post.timeAgo,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => _navigateToComments(post, index),
                  child: Text(
                    'View all ${post.comments} comments',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onPressed,
    Color? color,
    int? count,
  }) {
    return Row(
      children: [
        IconButton(
          icon: Icon(icon, color: color ?? Colors.black),
          onPressed: onPressed,
        ),
        if (count != null)
          Text(
            _formatCount(count),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color:
                  color == Colors.red ? Colors.black : (color ?? Colors.black),
            ),
          ),
      ],
    );
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }

  Widget _buildCarouselImages(List<String> images) {
    return SizedBox(
      height: 400,
      child: PageView.builder(
        itemCount: images.length,
        itemBuilder: (context, index) {
          return Image.network(
            images[index],
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                width: double.infinity,
                color: Colors.grey[300],
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.broken_image,
                          size: 48, color: Colors.grey[600]),
                      Text('Image not available',
                          style: TextStyle(color: Colors.grey[600])),
                    ],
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

// Add a new widget for the user search modal
class UserSearchModal extends StatefulWidget {
  const UserSearchModal({Key? key}) : super(key: key);

  @override
  State<UserSearchModal> createState() => _UserSearchModalState();
}

class _UserSearchModalState extends State<UserSearchModal> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  List<Map<String, dynamic>> _searchResults = [];
  bool _isSearching = false;
  final _supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    // Auto-focus the search field when modal opens
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _searchUsers(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);

    try {
      // Search users by name or username containing the query
      final response = await _supabase
          .from('profiles')
          .select('id, full_name, username, avatar_url, role, bio')
          .or('full_name.ilike.%$query%, username.ilike.%$query%')
          .limit(20);

      debugPrint('🔍 Found ${response.length} users for query: $query');

      if (mounted) {
        setState(() {
          _searchResults = List<Map<String, dynamic>>.from(response);
          _isSearching = false;
        });
      }
    } catch (e) {
      debugPrint('❌ Error searching users: $e');
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  void _navigateToUserProfile(Map<String, dynamic> user) {
    // Format user data for UserProfileScreen
    final userData = {
      'id': user['id'],
      'name': user['full_name'] ?? user['username'] ?? 'Unknown User',
      'avatar_url': user['avatar_url'],
      'bio': user['bio'] ?? '',
      'role': user['role'] ?? 'Sports Enthusiast',
      'image': user['avatar_url'], // Duplicate for compatibility
    };

    // Close the modal first
    Navigator.pop(context);

    // Navigate to user profile
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserProfileScreen(user: userData),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocus,
              decoration: InputDecoration(
                hintText: 'Search for users...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _searchUsers('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[200],
              ),
              textInputAction: TextInputAction.search,
              onChanged: (value) {
                // Debounce search to avoid too many requests
                Future.delayed(const Duration(milliseconds: 300), () {
                  if (_searchController.text == value) {
                    _searchUsers(value);
                  }
                });
              },
              onSubmitted: _searchUsers,
            ),
          ),

          // Search results
          Expanded(
            child: _isSearching
                ? const Center(child: CircularProgressIndicator())
                : _searchResults.isEmpty
                    ? _searchController.text.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.search,
                                    size: 64, color: Colors.grey[400]),
                                const SizedBox(height: 16),
                                Text(
                                  'Search for users',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.person_off,
                                    size: 64, color: Colors.grey[400]),
                                const SizedBox(height: 16),
                                Text(
                                  'No users found',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          )
                    : ListView.builder(
                        itemCount: _searchResults.length,
                        itemBuilder: (context, index) {
                          final user = _searchResults[index];
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundImage: user['avatar_url'] != null
                                  ? NetworkImage(user['avatar_url'])
                                  : null,
                              child: user['avatar_url'] == null
                                  ? Text(
                                      (user['full_name'] ??
                                              user['username'] ??
                                              'U')
                                          .toString()
                                          .substring(0, 1)
                                          .toUpperCase(),
                                    )
                                  : null,
                            ),
                            title: Text(
                              user['full_name'] ??
                                  user['username'] ??
                                  'Unknown User',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: user['role'] != null
                                ? Text(user['role'])
                                : null,
                            onTap: () => _navigateToUserProfile(user),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
