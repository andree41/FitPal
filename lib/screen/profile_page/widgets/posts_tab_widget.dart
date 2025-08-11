import 'package:flutter/material.dart';
import 'package:sport_community_finder/services/post_service.dart';

class PostsTabWidget extends StatefulWidget {
  final Map<String, dynamic> userData;

  const PostsTabWidget({super.key, required this.userData});

  @override
  State<PostsTabWidget> createState() => _PostsTabWidgetState();
}

class _PostsTabWidgetState extends State<PostsTabWidget> {
  final PostService _postService = PostService();
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final posts = await _postService.getUserPosts();

      final processedPosts = await Future.wait(posts.map((post) async {
        final likesCount = await _postService.getPostLikesCount(post['id']);
        final commentsCount =
            await _postService.getPostCommentsCount(post['id']);
        final createdAt = DateTime.parse(post['created_at']);
        final timeAgo = _postService.getTimeAgo(createdAt);

        // Determine post type based on post data
        String postType = 'image';
        if ((post['images'] as List).length > 1) {
          postType = 'carousel';
        } else if (post['type'] == 'video') {
          postType = 'video';
        }

        return {
          ...post,
          'likes': likesCount,
          'comments': commentsCount,
          'timeAgo': timeAgo,
          'type': postType,
        };
      }).toList());

      setState(() {
        _posts = processedPosts;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading posts: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_posts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_album_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No posts yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Share your sports activities with the community',
              style: TextStyle(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'My Posts',
                style: TextStyle(
                  fontSize: 24,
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
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _posts.length,
            itemBuilder: (context, index) {
              final post = _posts[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 24),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundImage: NetworkImage(post['profiles']
                                    ?['avatar_url'] ??
                                widget.userData['image']),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                post['profiles']?['full_name'] ??
                                    widget.userData['name'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              if (post['location'] != null)
                                Row(
                                  children: [
                                    Icon(
                                      Icons.location_on,
                                      size: 12,
                                      color: Colors.grey[600],
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      post['location'],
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
                            post['timeAgo'],
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // ...existing code...
                    if (post['type'] == 'image')
                      Image.network(
                        post['images'][0],
                        width: double.infinity,
                        height: 250,
                        fit: BoxFit.cover,
                      )
                    else if (post['type'] == 'carousel')
                      _buildCarouselIndicator(post['images'])
                    else if (post['type'] == 'video')
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Image.network(
                            post['video_thumbnail'] ?? post['images'][0],
                            width: double.infinity,
                            height: 250,
                            fit: BoxFit.cover,
                          ),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.5),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow,
                              color: Colors.white,
                              size: 36,
                            ),
                          ),
                          if (post['video_duration'] != null)
                            Positioned(
                              bottom: 16,
                              right: 16,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.7),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  post['video_duration'],
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 12),
                                ),
                              ),
                            ),
                        ],
                      ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          _buildActionButton(
                            icon: Icons.favorite_border,
                            label: '${post['likes']}',
                            onPressed: () {},
                          ),
                          const SizedBox(width: 24),
                          _buildActionButton(
                            icon: Icons.chat_bubble_outline,
                            label: '${post['comments']}',
                            onPressed: () {},
                          ),
                          const Spacer(),
                          _buildActionButton(
                            icon: Icons.bookmark_border,
                            label: '',
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      child: Text(post['caption'] ?? post['content'] ?? ''),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ...existing code...
  Widget _buildCarouselIndicator(List<dynamic> images) {
    return Stack(
      children: [
        SizedBox(
          height: 250,
          child: PageView.builder(
            itemCount: images.length,
            itemBuilder: (context, index) {
              return Image.network(
                images[index],
                width: double.infinity,
                fit: BoxFit.cover,
              );
            },
          ),
        ),
        Positioned(
          bottom: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                  '${images.length}',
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
    );
  }

  Widget _buildActionButton(
      {required IconData icon,
      required String label,
      required VoidCallback onPressed}) {
    return InkWell(
      onTap: onPressed,
      child: Row(
        children: [
          Icon(icon, size: 20),
          if (label.isNotEmpty) ...[
            const SizedBox(width: 4),
            Text(label),
          ]
        ],
      ),
    );
  }
}
