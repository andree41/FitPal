import 'package:flutter/material.dart';
import 'package:sport_community_finder/models/post_model.dart';
import 'package:sport_community_finder/services/feed_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CommentsScreen extends StatefulWidget {
  final Post post;

  const CommentsScreen({super.key, required this.post});

  @override
  State<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends State<CommentsScreen> {
  final FeedService _feedService = FeedService();
  final TextEditingController _commentController = TextEditingController();
  List<Map<String, dynamic>> _comments = [];
  bool _isLoading = true;
  bool _isSendingComment = false;
  final _supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    setState(() {
      _isLoading = true;
    });

    try {
      debugPrint('🔍 Fetching comments for post: ${widget.post.id}');

      final comments = await _feedService.getComments(widget.post.id);
      debugPrint('📊 Retrieved ${comments.length} comments from database');

      // Debug comment count discrepancy
      debugPrint('📊 Current post comment count: ${widget.post.comments}');
      debugPrint('📊 Actual comments in database: ${comments.length}');

      // Sort comments by date
      comments.sort((a, b) {
        final DateTime aDate = DateTime.parse(a['created_at']);
        final DateTime bDate = DateTime.parse(b['created_at']);
        return bDate.compareTo(aDate);
      });

      // Check for duplicates
      final commentIds = comments.map((c) => c['id']).toList();
      final uniqueIds = commentIds.toSet().toList();
      if (commentIds.length != uniqueIds.length) {
        debugPrint('⚠️ Warning: Found duplicate comments!');
      }

      // Update post comment count to match actual count from database
      widget.post.comments = comments.length;

      setState(() {
        _comments = comments;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ Error loading comments: $e');
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load comments: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _addComment() async {
    final commentText = _commentController.text.trim();
    if (commentText.isEmpty) return;

    final user = _supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to comment')),
      );
      return;
    }

    setState(() {
      _isSendingComment = true;
    });

    try {
      debugPrint('💬 Adding comment to post ${widget.post.id}');

      final commentData =
          await _feedService.addComment(widget.post.id, commentText);

      if (commentData != null) {
        debugPrint('✅ Comment added successfully: $commentData');
        _commentController.clear();

        setState(() {
          _comments.insert(0, commentData);
          widget.post.comments += 1;
        });

        debugPrint('📊 Current comment count: ${_comments.length}');
      } else {
        debugPrint('❌ Failed to add comment');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to add comment')),
        );
      }
    } catch (e) {
      debugPrint('❌ Error adding comment: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
    } finally {
      setState(() {
        _isSendingComment = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: const Text(
          'Comments',
          style: TextStyle(color: Colors.black),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadComments,
            tooltip: 'Refresh comments',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundImage: NetworkImage(widget.post.userAvatar),
                  radius: 18,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Updated caption styling to match app style
                      RichText(
                        text: TextSpan(
                          style: Theme.of(context).textTheme.bodyMedium,
                          children: [
                            TextSpan(
                              text: '${widget.post.username} ',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Colors.black87,
                              ),
                            ),
                            TextSpan(
                              text: widget.post.caption,
                              style: const TextStyle(
                                fontSize: 14,
                                height: 1.2,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.post.timeAgo,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _comments.isEmpty
                    ? _buildEmptyCommentsView()
                    : RefreshIndicator(
                        onRefresh: _loadComments,
                        child: ListView.separated(
                          itemCount: _comments.length,
                          separatorBuilder: (context, index) =>
                              const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final comment = _comments[index];
                            return _buildCommentItem(comment);
                          },
                        ),
                      ),
          ),
          _buildCommentInput(),
        ],
      ),
    );
  }

  Widget _buildEmptyCommentsView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            'No comments yet',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700]),
          ),
          const SizedBox(height: 8),
          Text(
            'Be the first to comment',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentInput() {
    // Get avatar URL
    String avatarUrl = 'https://via.placeholder.com/40';
    if (_supabase.auth.currentUser != null) {
      final metadata = _supabase.auth.currentUser?.userMetadata;
      if (metadata != null && metadata['avatar_url'] != null) {
        avatarUrl = metadata['avatar_url'];
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Fixed avatar image
          CircleAvatar(
            backgroundImage: NetworkImage(avatarUrl),
            radius: 18,
          ),

          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _commentController,
              decoration: InputDecoration(
                hintText: 'Add a comment...',
                hintStyle: TextStyle(color: Colors.grey[500]),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
              textCapitalization: TextCapitalization.sentences,
              maxLines: null,
              minLines: 1,
            ),
          ),
          const SizedBox(width: 12),
          _isSendingComment
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : InkWell(
                  onTap: _addComment,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _commentController.text.trim().isEmpty
                          ? Colors.grey[300]
                          : Theme.of(context).primaryColor,
                    ),
                    child: Icon(
                      Icons.send,
                      color: _commentController.text.trim().isEmpty
                          ? Colors.grey[600]
                          : Colors.white,
                      size: 20,
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildCommentItem(Map<String, dynamic> comment) {
    debugPrint('🏷️ Building comment item: $comment');

    final String content = comment['content'] ?? '';
    final profiles = comment['profiles'];

    String username = 'Unknown User';
    String avatarUrl = 'https://via.placeholder.com/40';

    if (profiles != null) {
      if (profiles is Map) {
        username = profiles['full_name'] ?? 'User';
        avatarUrl = profiles['avatar_url'] ?? 'https://via.placeholder.com/40';
      } else {
        debugPrint('⚠️ Unexpected profiles format: $profiles');
      }
    }

    String timeAgo;
    try {
      final DateTime commentDate = DateTime.parse(comment['created_at']);
      timeAgo = _feedService.getTimeAgo(commentDate);
    } catch (e) {
      debugPrint('⚠️ Error parsing date: $e');
      timeAgo = 'Recently';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundImage: NetworkImage(avatarUrl),
            radius: 16,
            onBackgroundImageError: (_, __) {},
            child: avatarUrl == 'https://via.placeholder.com/40'
                ? const Text('?', style: TextStyle(color: Colors.white))
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: Theme.of(context).textTheme.bodyMedium,
                    children: [
                      TextSpan(
                        text: '$username ',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                      TextSpan(
                        text: content,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.2,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      timeAgo,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(width: 16),
                    InkWell(
                      onTap: () {},
                      child: Text(
                        'Like',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[700],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    InkWell(
                      onTap: () {},
                      child: Text(
                        'Reply',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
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
    );
  }
}
