import 'package:flutter/material.dart';
import 'package:sport_community_finder/models/post_model.dart';
import 'dart:math';

class CreateFeedScreen extends StatefulWidget {
  final String userId;

  const CreateFeedScreen({
    super.key,
    required this.userId,
  });

  @override
  State<CreateFeedScreen> createState() => _CreateFeedScreenState();
}

class _CreateFeedScreenState extends State<CreateFeedScreen> {
  final TextEditingController _captionController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  // Selected media type
  String _selectedMediaType = 'Gallery'; // 'Gallery', 'Photo', or 'Video'

  // Mock selected images
  List<String> _selectedImages = [];

  // Mock available images for demo purposes
  final List<String> _mockImages = [
    'https://images.unsplash.com/photo-1546519638-68e109498ffc',
    'https://images.unsplash.com/photo-1552674605-db6ffd4facb5',
    'https://images.unsplash.com/photo-1579952363873-27f3bade9f55',
    'https://images.unsplash.com/photo-1595435934249-5df7ed86e1c0',
    'https://images.unsplash.com/photo-1599447421416-3414985e6928',
    'https://images.unsplash.com/photo-1526676237343-ca4b7a5d0fb4',
  ];

  // Mock camera preview images
  final List<String> _mockCameraPreviewImages = [
    'https://images.unsplash.com/photo-1512412046876-f386342eddb3',
    'https://images.unsplash.com/photo-1517836357463-d25dfeac3438',
    'https://images.unsplash.com/photo-1574629810360-7efbbe195018',
  ];

  // Mock video preview images
  final List<String> _mockVideoPreviewImages = [
    'https://images.unsplash.com/photo-1574680096145-d05b474e2155',
    'https://images.unsplash.com/photo-1576525865260-9f0e7cfb02b3',
    'https://images.unsplash.com/photo-1597347316205-36f6c451902a',
  ];

  // Currently selected image for preview
  String? _currentImage;

  // Mock video recording state
  bool _isRecordingVideo = false;
  int _recordingDuration = 0;

  // Mock photo effect selection
  int _selectedPhotoEffect = 0;
  final List<String> _photoEffects = ['Normal', 'B&W', 'Retro', 'Vivid'];

  @override
  void initState() {
    super.initState();
    // Select the first image by default if available
    if (_mockImages.isNotEmpty) {
      _currentImage = _mockImages.first;
      _selectedImages = [_currentImage!];
    }
  }

  @override
  void dispose() {
    _captionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: const Text('New Post', style: TextStyle(color: Colors.black)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_selectedMediaType == 'Gallery')
            TextButton(
              onPressed: _selectedImages.isNotEmpty ? _createPost : null,
              child: Text(
                'Share',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _selectedImages.isNotEmpty
                      ? Theme.of(context).primaryColor
                      : Colors.grey[400],
                  fontSize: 16,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Main content area
          Expanded(
            child: _buildMainContentArea(),
          ),

          // Bottom media selector
          if (_selectedMediaType == 'Gallery')
            _buildGallerySelector()
          else if (_selectedMediaType == 'Photo')
            _buildPhotoModeControls()
          else if (_selectedMediaType == 'Video')
            _buildVideoModeControls(),

          // Media type selector
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Colors.grey.shade300, width: 0.5),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMediaTypeButton('Gallery', Icons.photo_library),
                _buildMediaTypeButton('Photo', Icons.photo_camera),
                _buildMediaTypeButton('Video', Icons.videocam),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContentArea() {
    switch (_selectedMediaType) {
      case 'Gallery':
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Image preview
              if (_currentImage != null)
                Container(
                  height: 350,
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: NetworkImage(_currentImage!),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),

              // Caption input
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundImage: NetworkImage(_mockImages.first),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _captionController,
                        decoration: const InputDecoration(
                          hintText: 'Write a caption...',
                          border: InputBorder.none,
                        ),
                        maxLines: 5,
                        minLines: 1,
                      ),
                    ),
                  ],
                ),
              ),

              const Divider(),

              // Location input
              _buildLocationInput(),
            ],
          ),
        );
      case 'Photo':
        return _buildCameraPreview();
      case 'Video':
        return _buildVideoPreview();
      default:
        return Container();
    }
  }

  Widget _buildLocationInput() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: GestureDetector(
        onTap: () {
          // In a real app, this would show location selector
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location selector would open here')),
          );
        },
        child: Row(
          children: [
            const Icon(Icons.location_on_outlined, color: Colors.black87),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _locationController,
                decoration: const InputDecoration(
                  hintText: 'Add location',
                  border: InputBorder.none,
                ),
                enabled: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGallerySelector() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: Container(
        height: 120,
        padding: const EdgeInsets.only(bottom: 16, top: 8),
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          itemCount: _mockImages.length,
          itemBuilder: (context, index) {
            final String image = _mockImages[index];
            final bool isSelected = _currentImage == image;

            return GestureDetector(
              onTap: () {
                setState(() {
                  _currentImage = image;
                  if (!_selectedImages.contains(image)) {
                    _selectedImages.add(image);
                  }
                });
              },
              child: Container(
                width: 100,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  border: isSelected
                      ? Border.all(
                          color: Theme.of(context).primaryColor, width: 2)
                      : null,
                  image: DecorationImage(
                    image: NetworkImage('$image?w=200'),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPhotoModeControls() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      color: Colors.black,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Flash toggle
          IconButton(
            icon: const Icon(Icons.flash_off, color: Colors.white, size: 28),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Flash mode toggled')),
              );
            },
          ),

          // Capture button
          GestureDetector(
            onTap: _capturePhoto,
            child: Container(
              height: 70,
              width: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: Padding(
                padding: const EdgeInsets.all(3.0),
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),

          // Camera flip
          IconButton(
            icon: const Icon(Icons.flip_camera_ios,
                color: Colors.white, size: 28),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Camera flipped')),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVideoModeControls() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      color: Colors.black,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Timer display when recording
          if (_isRecordingVideo)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                // ignore: deprecated_member_use
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.circle, color: Colors.red, size: 12),
                  const SizedBox(width: 4),
                  Text(
                    _formatDuration(_recordingDuration),
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),

          // Record button
          GestureDetector(
            onTap: _toggleVideoRecording,
            child: Container(
              height: 70,
              width: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: Padding(
                padding: const EdgeInsets.all(3.0),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isRecordingVideo ? Colors.red : Colors.white,
                  ),
                ),
              ),
            ),
          ),

          // Camera flip
          IconButton(
            icon: const Icon(Icons.flip_camera_ios,
                color: Colors.white, size: 28),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Camera flipped')),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    // Get a random mock camera image for preview
    final previewImage = _mockCameraPreviewImages[
        Random().nextInt(_mockCameraPreviewImages.length)];

    return Stack(
      children: [
        // Camera preview
        Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            image: DecorationImage(
              image: NetworkImage(previewImage),
              fit: BoxFit.cover,
            ),
          ),
        ),

        // Photo effects at the top
        Positioned(
          top: 16,
          left: 0,
          right: 0,
          child: Center(
            child: SizedBox(
              height: 40,
              child: ListView.builder(
                shrinkWrap: true,
                scrollDirection: Axis.horizontal,
                itemCount: _photoEffects.length,
                itemBuilder: (context, index) {
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedPhotoEffect = index;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: _selectedPhotoEffect == index
                            ? Colors.white
                            : Colors.black26,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _photoEffects[index],
                        style: TextStyle(
                          color: _selectedPhotoEffect == index
                              ? Colors.black
                              : Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVideoPreview() {
    // Get a random mock video image for preview
    final previewImage = _mockVideoPreviewImages[
        Random().nextInt(_mockVideoPreviewImages.length)];

    return Stack(
      children: [
        // Video preview
        Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            image: DecorationImage(
              image: NetworkImage(previewImage),
              fit: BoxFit.cover,
            ),
          ),
        ),

        // Recording indicator
        if (_isRecordingVideo)
          Positioned(
            top: 16,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatDuration(_recordingDuration),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMediaTypeButton(String type, IconData icon) {
    final bool isSelected = _selectedMediaType == type;

    return InkWell(
      onTap: () {
        setState(() {
          // Reset recording state when switching modes
          if (_selectedMediaType == 'Video' && _isRecordingVideo) {
            _isRecordingVideo = false;
            _recordingDuration = 0;
          }
          _selectedMediaType = type;
        });
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? Theme.of(context).primaryColor : Colors.black54,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            type,
            style: TextStyle(
              color:
                  isSelected ? Theme.of(context).primaryColor : Colors.black54,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  // Method to capture a photo
  void _capturePhoto() {
    // Simulate photo capture with a random image
    final random = Random().nextInt(_mockCameraPreviewImages.length);
    final capturedPhoto = _mockCameraPreviewImages[random];

    setState(() {
      _selectedImages = [capturedPhoto];
      _currentImage = capturedPhoto;
      _selectedMediaType = 'Gallery'; // Switch to gallery mode after capture
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Photo captured!')),
    );
  }

  // Method to toggle video recording
  void _toggleVideoRecording() {
    if (_isRecordingVideo) {
      // Stop recording
      setState(() {
        _isRecordingVideo = false;
      });

      // Simulate video capture with a random image
      final random = Random().nextInt(_mockVideoPreviewImages.length);
      final capturedVideo = _mockVideoPreviewImages[random];

      setState(() {
        _selectedImages = [capturedVideo];
        _currentImage = capturedVideo;
        _selectedMediaType =
            'Gallery'; // Switch to gallery mode after recording
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Video recorded!')),
      );
    } else {
      // Start recording
      setState(() {
        _isRecordingVideo = true;
        _recordingDuration = 0;
      });

      // Simulate increasing duration
      Future.delayed(const Duration(seconds: 1), () {
        if (_isRecordingVideo) {
          _incrementRecordingDuration();
        }
      });
    }
  }

  // Increment recording duration
  void _incrementRecordingDuration() {
    if (_isRecordingVideo && mounted) {
      setState(() {
        _recordingDuration++;
      });

      // Auto-stop at 60 seconds for demo purposes
      if (_recordingDuration >= 60) {
        _toggleVideoRecording();
        return;
      }

      Future.delayed(const Duration(seconds: 1), () {
        _incrementRecordingDuration();
      });
    }
  }

  // Format seconds to mm:ss
  String _formatDuration(int seconds) {
    final minutes = (seconds / 60).floor().toString().padLeft(2, '0');
    final remainingSeconds = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainingSeconds';
  }

  // Method to handle post creation
  void _createPost() {
    // Ensure we have images selected
    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one image')),
      );
      return;
    }

    // Generate a random ID for the post
    final String postId =
        'post_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(1000)}';

    // Determine post type based on content
    String postType = 'photo';
    if (_selectedImages.length > 1) {
      postType = 'carousel';
    } else if (_selectedImages.first.contains('video')) {
      postType = 'video';
    }

    // Create a Post object
    final Post newPost = Post(
      id: postId,
      userId: widget.userId,
      type: postType,
      caption: _captionController.text,
      images: List.from(_selectedImages),
      videoThumbnail: postType == 'video' ? _selectedImages.first : null,
      videoDuration: postType == 'video'
          ? '0:${_recordingDuration.toString().padLeft(2, '0')}'
          : null,
      likes: 0,
      comments: 0,
      saves: 0,
      timeAgo: 'Just now',
      location: _locationController.text,
      tags: [],
      isSaved: false,
      isLiked: false,
      username: 'Current User', // Add username parameter
      userAvatar: 'https://via.placeholder.com/150', // Add userAvatar parameter
    );

    // Return the post to the previous screen
    Navigator.pop(context, newPost);
  }
}
