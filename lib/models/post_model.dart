// lib/models/post_model.dart

class Post {
  final String id;
  final String userId;
  final String type;
  final String caption;
  final List<String> images;
  final String? videoThumbnail;
  final String? videoDuration;
  int likes;
  int comments;
  int saves;
  final String timeAgo;
  final String location;
  final List<String> tags;
  bool isLiked;
  bool isSaved;

  // Add these new fields for user information
  final String username;
  final String userAvatar;

  Post({
    required this.id,
    required this.userId,
    required this.type,
    required this.caption,
    required this.images,
    this.videoThumbnail,
    this.videoDuration,
    required this.likes,
    required this.comments,
    required this.saves,
    required this.timeAgo,
    required this.location,
    required this.tags,
    this.isLiked = false,
    this.isSaved = false,
    required this.username,
    required this.userAvatar,
  });

  Post copyWith({
    String? id,
    String? userId,
    String? type,
    String? caption,
    List<String>? images,
    String? videoThumbnail,
    String? videoDuration,
    int? likes,
    int? comments,
    int? saves,
    String? timeAgo,
    String? location,
    List<String>? tags,
    bool? isLiked,
    bool? isSaved,
    String? username,
    String? userAvatar,
  }) {
    return Post(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      caption: caption ?? this.caption,
      images: images ?? this.images,
      videoThumbnail: videoThumbnail ?? this.videoThumbnail,
      videoDuration: videoDuration ?? this.videoDuration,
      likes: likes ?? this.likes,
      comments: comments ?? this.comments,
      saves: saves ?? this.saves,
      timeAgo: timeAgo ?? this.timeAgo,
      location: location ?? this.location,
      tags: tags ?? this.tags,
      isLiked: isLiked ?? this.isLiked,
      isSaved: isSaved ?? this.isSaved,
      username: username ?? this.username,
      userAvatar: userAvatar ?? this.userAvatar,
    );
  }
}
