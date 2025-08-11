import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/post_model.dart';

class FeedService {
  final _supabase = Supabase.instance.client;

  // Get feed posts with improved error handling and logging
  Future<List<Post>> getFeedPosts() async {
    try {
      debugPrint('🔍 Fetching posts from Supabase...');

      // Fix the join syntax - use proper foreign key relationship
      // The issue is that Supabase couldn't find a direct relationship between 'posts' and 'user_id'
      final response = await _supabase.from('posts').select('''
          *,
          profiles(full_name, avatar_url)
        ''').order('created_at', ascending: false).limit(20);

      debugPrint('📊 Retrieved ${response.length} posts from database');

      if (response.isEmpty) {
        debugPrint('⚠️ No posts found in database');
        return [];
      }

      // Convert each post from the response
      List<Post> posts = [];
      for (final post in response) {
        try {
          // Check if current user liked or saved this post
          final user = _supabase.auth.currentUser;
          bool isLiked = false;
          bool isSaved = false;

          if (user != null) {
            // Check if user liked this post
            final likesResponse = await _supabase
                .from('post_interactions')
                .select('id')
                .eq('post_id', post['id'])
                .eq('user_id', user.id)
                .eq('interaction_type', 'like')
                .limit(1);
            isLiked = likesResponse.isNotEmpty;

            // Check if user saved this post
            final savesResponse = await _supabase
                .from('post_interactions')
                .select('id')
                .eq('post_id', post['id'])
                .eq('user_id', user.id)
                .eq('interaction_type', 'save')
                .limit(1);
            isSaved = savesResponse.isNotEmpty;
          }

          // Get like count
          final likesCount = await _getLikesCount(post['id']);

          // Get saves count
          final savesCount = await _getSavesCount(post['id']);

          // Get comment count
          final commentsCount = await _getCommentsCount(post['id']);

          // Calculate relative time
          final timeAgo = _getTimeAgo(DateTime.parse(post['created_at']));

          final username = post['profiles'] != null
              ? post['profiles']['full_name'] ?? 'Unknown User'
              : 'Unknown User';

          final userAvatar = post['profiles'] != null
              ? post['profiles']['avatar_url'] ??
                  'https://via.placeholder.com/150'
              : 'https://via.placeholder.com/150';

          debugPrint('🖼️ Post ${post['id']} images: ${post['images']}');

          // Parse image list safely
          List<String> images = [];
          if (post['images'] != null) {
            if (post['images'] is List) {
              images = List<String>.from(post['images']);
            } else {
              debugPrint('⚠️ Images not in expected format: ${post['images']}');
            }
          }

          if (images.isEmpty) {
            // Add a placeholder if no images
            images = ['https://via.placeholder.com/400?text=No+Image'];
          }

          // Create post object
          posts.add(Post(
            id: post['id'],
            userId: post['user_id'],
            type: post['type'] ?? 'photo',
            caption: post['caption'] ?? '',
            images: images,
            videoThumbnail: post['video_thumbnail'],
            videoDuration: post['video_duration'],
            likes: likesCount,
            comments: commentsCount,
            saves: savesCount,
            timeAgo: timeAgo,
            location: post['location'] ?? '',
            tags: post['tags'] != null ? List<String>.from(post['tags']) : [],
            isLiked: isLiked,
            isSaved: isSaved,
            username: username,
            userAvatar: userAvatar,
          ));
        } catch (e) {
          debugPrint('⚠️ Error processing post ${post['id']}: $e');
        }
      }

      debugPrint('✅ Successfully processed ${posts.length} posts');
      return posts;
    } catch (e) {
      debugPrint('❌ Error fetching posts: $e');
      return [];
    }
  }

  // Helper methods to simplify counts retrieval
  Future<int> _getLikesCount(String postId) async {
    try {
      final response = await _supabase
          .from('post_interactions')
          .select('id')
          .eq('post_id', postId)
          .eq('interaction_type', 'like');
      return response.length;
    } catch (e) {
      debugPrint('Error getting likes count: $e');
      return 0;
    }
  }

  Future<int> _getSavesCount(String postId) async {
    try {
      final response = await _supabase
          .from('post_interactions')
          .select('id')
          .eq('post_id', postId)
          .eq('interaction_type', 'save');
      return response.length;
    } catch (e) {
      debugPrint('Error getting saves count: $e');
      return 0;
    }
  }

  Future<int> _getCommentsCount(String postId) async {
    try {
      final response = await _supabase
          .from('post_comments')
          .select('id')
          .eq('post_id', postId);
      return response.length;
    } catch (e) {
      debugPrint('Error getting comments count: $e');
      return 0;
    }
  }

  // Like or unlike a post
  Future<bool> toggleLike(Post post) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return false;

      if (post.isLiked) {
        // Unlike - delete the interaction
        await _supabase
            .from('post_interactions')
            .delete()
            .eq('post_id', post.id)
            .eq('user_id', user.id)
            .eq('interaction_type', 'like');
      } else {
        // Like - add an interaction
        await _supabase.from('post_interactions').insert({
          'post_id': post.id,
          'user_id': user.id,
          'interaction_type': 'like',
        });
      }

      return true;
    } catch (e) {
      debugPrint('Error toggling like: $e');
      return false;
    }
  }

  // Save or unsave a post
  Future<bool> toggleSave(Post post) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return false;

      if (post.isSaved) {
        // Unsave
        await _supabase
            .from('post_interactions')
            .delete()
            .eq('post_id', post.id)
            .eq('user_id', user.id)
            .eq('interaction_type', 'save');
      } else {
        // Save
        await _supabase.from('post_interactions').insert({
          'post_id': post.id,
          'user_id': user.id,
          'interaction_type': 'save',
        });
      }

      return true;
    } catch (e) {
      debugPrint('Error toggling save: $e');
      return false;
    }
  }

  // Create a new post
  Future<Post?> createPost({
    required String type,
    required String caption,
    required List<String> images,
    String? videoThumbnail,
    String? videoDuration,
    String? location,
    List<String> tags = const [],
  }) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return null;

      // Get user profile info before creating post
      final profileData = await _supabase
          .from('profiles')
          .select('full_name, avatar_url')
          .eq('id', user.id)
          .single();

      // Create the post
      final response = await _supabase
          .from('posts')
          .insert({
            'user_id': user.id,
            'type': type,
            'caption': caption,
            'images': images,
            'video_thumbnail': videoThumbnail,
            'video_duration': videoDuration,
            'location': location,
            'tags': tags,
          })
          .select()
          .single();

      return Post(
        id: response['id'],
        userId: user.id,
        type: type,
        caption: caption,
        images: images,
        videoThumbnail: videoThumbnail,
        videoDuration: videoDuration,
        likes: 0,
        comments: 0,
        saves: 0,
        timeAgo: 'Just now',
        location: location ?? '',
        tags: tags,
        isLiked: false,
        isSaved: false,
        username: profileData['full_name'] ?? 'Unknown User',
        userAvatar:
            profileData['avatar_url'] ?? 'https://via.placeholder.com/150',
      );
    } catch (e) {
      debugPrint('Error creating post: $e');
      return null;
    }
  }

  // Update an existing post
  Future<Post?> updatePost({
    required String postId,
    String? caption,
    String? location,
    List<String>? tags,
  }) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return null;

      // Ensure the user owns this post
      final postCheck = await _supabase
          .from('posts')
          .select('user_id')
          .eq('id', postId)
          .single();

      if (postCheck['user_id'] != user.id) {
        throw Exception('Not authorized to update this post');
      }

      // Update the post
      final updateData = {
        if (caption != null) 'caption': caption,
        if (location != null) 'location': location,
        if (tags != null) 'tags': tags,
        'updated_at': DateTime.now().toIso8601String(),
      };

      final response = await _supabase
          .from('posts')
          .update(updateData)
          .eq('id', postId)
          .select()
          .single();

      // Get the updated post
      final updatedPost = await getPostById(postId);
      return updatedPost;
    } catch (e) {
      debugPrint('Error updating post: $e');
      return null;
    }
  }

  // Delete a post
  Future<bool> deletePost(String postId) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return false;

      // Ensure the user owns this post
      final postCheck = await _supabase
          .from('posts')
          .select('user_id')
          .eq('id', postId)
          .single();

      if (postCheck['user_id'] != user.id) {
        throw Exception('Not authorized to delete this post');
      }

      // First delete all related data (interactions, comments)
      await _supabase.from('post_interactions').delete().eq('post_id', postId);

      await _supabase.from('post_comments').delete().eq('post_id', postId);

      // Then delete the post itself
      await _supabase.from('posts').delete().eq('id', postId);

      return true;
    } catch (e) {
      debugPrint('Error deleting post: $e');
      return false;
    }
  }

  // Get a single post by ID
  Future<Post?> getPostById(String postId) async {
    try {
      final response = await _supabase.from('posts').select('''
            *,
            profiles(full_name, avatar_url)
          ''').eq('id', postId).single();

      // Get current user status
      final user = _supabase.auth.currentUser;
      bool isLiked = false;
      bool isSaved = false;

      if (user != null) {
        // Check like status
        final likesResponse = await _supabase
            .from('post_interactions')
            .select('id')
            .eq('post_id', postId)
            .eq('user_id', user.id)
            .eq('interaction_type', 'like')
            .limit(1);
        isLiked = likesResponse.isNotEmpty;

        // Check save status
        final savesResponse = await _supabase
            .from('post_interactions')
            .select('id')
            .eq('post_id', postId)
            .eq('user_id', user.id)
            .eq('interaction_type', 'save')
            .limit(1);
        isSaved = savesResponse.isNotEmpty;
      }

      // Get counts using updated methods
      final likesCount = await _getLikesCount(postId);
      final savesCount = await _getSavesCount(postId);
      final commentsCount = await _getCommentsCount(postId);

      final timeAgo = _getTimeAgo(DateTime.parse(response['created_at']));

      return Post(
        id: response['id'],
        userId: response['user_id'],
        type: response['type'] ?? 'photo',
        caption: response['caption'] ?? '',
        images: List<String>.from(response['images'] ?? []),
        videoThumbnail: response['video_thumbnail'],
        videoDuration: response['video_duration'],
        likes: likesCount,
        comments: commentsCount,
        saves: savesCount,
        timeAgo: timeAgo,
        location: response['location'] ?? '',
        tags:
            response['tags'] != null ? List<String>.from(response['tags']) : [],
        isLiked: isLiked,
        isSaved: isSaved,
        username:
            response['profiles'] != null && response['profiles'].isNotEmpty
                ? response['profiles']['full_name'] ?? 'Unknown User'
                : 'Unknown User',
        userAvatar:
            response['profiles'] != null && response['profiles'].isNotEmpty
                ? response['profiles']['avatar_url'] ??
                    'https://via.placeholder.com/150'
                : 'https://via.placeholder.com/150',
      );
    } catch (e) {
      debugPrint('Error getting post by ID: $e');
      return null;
    }
  }

  // Add a comment to a post - Fix with proper return type
  Future<Map<String, dynamic>?> addComment(
      String postId, String comment) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return null;

      debugPrint('💬 Adding comment for post $postId by user ${user.id}');

      // First, insert the comment without selecting
      final response = await _supabase.from('post_comments').insert({
        'post_id': postId,
        'user_id': user.id,
        'content': comment,
      }).select();

      if (response == null || response.isEmpty) {
        throw Exception('Failed to create comment: No response data');
      }

      // Convert dynamic map to Map<String, dynamic>
      final commentData = Map<String, dynamic>.from(response[0]);
      debugPrint('✅ Comment added with ID: ${commentData['id']}');

      // Separately get profile information and convert to proper type
      final rawProfileData = await _supabase
          .from('profiles')
          .select('full_name, avatar_url')
          .eq('id', user.id)
          .single();

      final profileData = Map<String, dynamic>.from(rawProfileData);

      // Create final comment object with explicit type declaration
      final Map<String, dynamic> result = {
        ...commentData,
        'profiles': profileData,
      };

      return result;
    } catch (e) {
      debugPrint('❌ Error adding comment: $e');
      if (e is PostgrestException) {
        debugPrint('📛 Supabase Error Code: ${e.code}');
        debugPrint('📛 Supabase Error Message: ${e.message}');
      }
      return null;
    }
  }

  // Get comments for a post - Fixed to ensure proper profile joining
  Future<List<Map<String, dynamic>>> getComments(String postId) async {
    try {
      debugPrint('🔍 Fetching comments for post ID: $postId');

      // Fix: Use a simpler query first to ensure it works
      final List<dynamic> response = await _supabase
          .from('post_comments')
          .select('*, user_id') // Get user_id explicitly
          .eq('post_id', postId)
          .order('created_at', ascending: false);

      debugPrint('📊 Raw comments response format: ${response.runtimeType}');

      // Process comments and manually fetch profiles to avoid join issues
      final comments = <Map<String, dynamic>>[];

      for (final item in response) {
        try {
          final comment = Map<String, dynamic>.from(item);

          // Separately fetch profile data to avoid join issues
          final userId = comment['user_id'];
          if (userId != null) {
            final profileData = await _supabase
                .from('profiles')
                .select('full_name, avatar_url')
                .eq('id', userId)
                .maybeSingle();

            comment['profiles'] = profileData ??
                {
                  'full_name': 'Unknown User',
                  'avatar_url': 'https://via.placeholder.com/40'
                };
          }

          comments.add(comment);
        } catch (e) {
          debugPrint('⚠️ Error processing comment: $e');
        }
      }

      debugPrint('📊 Processed ${comments.length} comments with profiles');
      return comments;
    } catch (e) {
      debugPrint('❌ Error getting comments: $e');
      if (e is PostgrestException) {
        debugPrint('📛 Supabase Error Code: ${e.code}');
        debugPrint('📛 Supabase Error Message: ${e.message}');
        debugPrint('📛 Supabase Error Details: ${e.details}');
      }
      return [];
    }
  }

  // Delete a comment
  Future<bool> deleteComment(String commentId) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return false;

      // Check if user owns this comment
      final commentCheck = await _supabase
          .from('post_comments')
          .select('user_id')
          .eq('id', commentId)
          .single();

      if (commentCheck['user_id'] != user.id) {
        throw Exception('Not authorized to delete this comment');
      }

      await _supabase.from('post_comments').delete().eq('id', commentId);

      return true;
    } catch (e) {
      debugPrint('Error deleting comment: $e');
      return false;
    }
  }

  // Get saved posts for the current user
  Future<List<Post>> getSavedPosts() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return [];

      debugPrint('🔍 Fetching saved posts for user ${user.id}...');

      // Get post IDs that the user has saved
      final savedInteractions = await _supabase
          .from('post_interactions')
          .select('post_id')
          .eq('user_id', user.id)
          .eq('interaction_type', 'save');

      if (savedInteractions.isEmpty) {
        debugPrint('No saved posts found for this user');
        return [];
      }

      // Extract post IDs from saved interactions
      final savedPostIds = savedInteractions
          .map<String>((interaction) => interaction['post_id'] as String)
          .toList();

      debugPrint('Found ${savedPostIds.length} saved post IDs');

      // Fetch the full post data for each saved post
      List<Post> savedPosts = [];

      for (final postId in savedPostIds) {
        try {
          final post = await getPostById(postId);
          if (post != null) {
            // Ensure the post is marked as saved since we're in the saved posts screen
            savedPosts.add(post.copyWith(isSaved: true));
          }
        } catch (e) {
          debugPrint('Error fetching saved post $postId: $e');
        }
      }

      debugPrint('Successfully retrieved ${savedPosts.length} saved posts');
      return savedPosts;
    } catch (e) {
      debugPrint('Error fetching saved posts: $e');
      return [];
    }
  }

  // Helper method to calculate relative time
  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}y ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}mo ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  // For generalized access, create a public version
  String getTimeAgo(DateTime dateTime) {
    return _getTimeAgo(dateTime);
  }
}
