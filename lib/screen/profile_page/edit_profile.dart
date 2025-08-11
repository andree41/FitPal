import 'dart:io';

import 'package:flutter/material.dart';
import 'package:sport_community_finder/services/image_service.dart';
import 'package:sport_community_finder/services/profile_service.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> userData;

  const EditProfileScreen({Key? key, required this.userData}) : super(key: key);

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final ImageService _imageService = ImageService();
  final ProfileService _profileService = ProfileService();
  bool _isLoading = false;
  File? _imageFile;
  String? _imageUrl;
  bool _isImageChanged = false;
  bool _useDefaultAvatar = false;

  // Controllers
  late TextEditingController _nameController;
  late TextEditingController _bioController;
  late TextEditingController _locationController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late String _role;

  final List<String> _roleOptions = [
    'Sports Enthusiast',
    'Athlete',
    'Coach',
    'Club Manager',
    'Event Organizer',
    'Sports Professional'
  ];

  // Define default profile pictures
  final List<String> _defaultProfilePics = [
    'https://ksfzbqmbipuudtanhhun.supabase.co/storage/v1/object/public/default-profile//boy1.png',
    'https://ksfzbqmbipuudtanhhun.supabase.co/storage/v1/object/public/default-profile//boy2.png',
    'https://ksfzbqmbipuudtanhhun.supabase.co/storage/v1/object/public/default-profile//girl1.png',
    'https://ksfzbqmbipuudtanhhun.supabase.co/storage/v1/object/public/default-profile//girl2.png',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.userData['name']);
    _bioController = TextEditingController(text: widget.userData['bio']);
    _locationController =
        TextEditingController(text: widget.userData['location']);
    _emailController = TextEditingController(text: widget.userData['email']);
    _phoneController =
        TextEditingController(text: widget.userData['phone'] ?? '');

    // Fix the late initialization error by providing a default value
    _role = widget.userData['role'] ??
        _roleOptions[0]; // Use first option as default

    _imageUrl = widget.userData['image'];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _locationController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // Show image source selection dialog
  Future<void> _showImageSourceDialog() async {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text(
                  'Select Profile Photo',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primaryContainer
                          .withOpacity(0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.photo_library,
                        color: Theme.of(context).colorScheme.primary),
                  ),
                  title: const Text('Choose from Gallery'),
                  onTap: () async {
                    Navigator.pop(context);
                    await _pickImage();
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primaryContainer
                          .withOpacity(0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.camera_alt,
                        color: Theme.of(context).colorScheme.primary),
                  ),
                  title: const Text('Take a Photo'),
                  onTap: () async {
                    Navigator.pop(context);
                    await _takePhoto();
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primaryContainer
                          .withOpacity(0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.style,
                        color: Theme.of(context).colorScheme.primary),
                  ),
                  title: const Text('Choose Default Profile Picture'),
                  onTap: () {
                    Navigator.pop(context);
                    _showDefaultProfilePics();
                  },
                ),
                if (_imageUrl != null && _imageUrl!.isNotEmpty)
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.delete, color: Colors.red.shade700),
                    ),
                    title: const Text('Remove Current Photo'),
                    onTap: () {
                      Navigator.pop(context);
                      setState(() {
                        _useDefaultAvatar = true;
                        _imageUrl = null;
                        _imageFile = null;
                        _isImageChanged = true;
                      });
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Show default profile pictures for selection
  Future<void> _showDefaultProfilePics() async {
    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Select Default Profile Picture',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                GridView.builder(
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: _defaultProfilePics.length,
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _imageUrl = _defaultProfilePics[index];
                          _imageFile = null;
                          _useDefaultAvatar = false;
                          _isImageChanged = true;
                        });
                        Navigator.pop(context);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Theme.of(context).colorScheme.primary,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            _defaultProfilePics[index],
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  value: loadingProgress.expectedTotalBytes !=
                                          null
                                      ? loadingProgress.cumulativeBytesLoaded /
                                          loadingProgress.expectedTotalBytes!
                                      : null,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Pick image from gallery
  Future<void> _pickImage() async {
    setState(() => _isLoading = true);

    final File? imageFile = await _imageService.pickImageFromGallery();
    if (imageFile != null) {
      setState(() {
        _imageFile = imageFile;
        _useDefaultAvatar = false;
        _isImageChanged = true;
      });
    }

    setState(() => _isLoading = false);
  }

  // Take a photo with camera
  Future<void> _takePhoto() async {
    setState(() => _isLoading = true);

    final File? imageFile = await _imageService.takePhoto();
    if (imageFile != null) {
      setState(() {
        _imageFile = imageFile;
        _useDefaultAvatar = false;
        _isImageChanged = true;
      });
    }

    setState(() => _isLoading = false);
  }

  // Save profile changes
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    _formKey.currentState!.save();
    setState(() => _isLoading = true);

    try {
      String? newImageUrl = _imageUrl;

      // Handle image changes
      if (_isImageChanged) {
        // Delete old image if there was one and we're not keeping it
        // But don't delete default profile pics or placeholder avatars
        if (_imageUrl != null &&
            _imageUrl!.isNotEmpty &&
            !_imageUrl!.contains('pravatar.cc') &&
            !_defaultProfilePics.contains(_imageUrl)) {
          await _imageService.deleteProfileImage(_imageUrl!);
        }

        // Upload new image if selected
        if (_imageFile != null) {
          newImageUrl = await _imageService.uploadProfileImage(_imageFile!);
        } else if (_useDefaultAvatar) {
          // Use default avatar
          newImageUrl = 'https://i.pravatar.cc/150?img=32';
        }
        // If a default profile pic was selected, _imageUrl already contains it
      }

      // Prepare updated user data
      final updatedUserData = {
        'name': _nameController.text,
        'bio': _bioController.text,
        'location': _locationController.text,
        'role': _role,
        'email': _emailController.text,
        'phone': _phoneController.text,
        'image': newImageUrl,
      };

      // Update profile data
      await _profileService.updateProfile(updatedUserData);

      // Return updated data to previous screen
      if (mounted) {
        Navigator.of(context).pop(updatedUserData);
      }
    } catch (e) {
      debugPrint('Error saving profile: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving profile: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveProfile,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
      body: _isLoading && _imageFile == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Profile Image Selector
                      Center(
                        child: Stack(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Theme.of(context).colorScheme.primary,
                                  width: 2,
                                ),
                              ),
                              child: _imageFile != null
                                  ? CircleAvatar(
                                      radius: 60,
                                      backgroundImage: FileImage(_imageFile!),
                                    )
                                  : CircleAvatar(
                                      radius: 60,
                                      backgroundImage: _useDefaultAvatar
                                          ? const NetworkImage(
                                              'https://i.pravatar.cc/150?img=32')
                                          : NetworkImage(_imageUrl ??
                                              'https://i.pravatar.cc/150?img=32'),
                                    ),
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.camera_alt,
                                      color: Colors.white),
                                  onPressed: _showImageSourceDialog,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Name Field
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Name',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Email Field
                      TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.email),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Phone Field
                      TextFormField(
                        controller: _phoneController,
                        decoration: const InputDecoration(
                          labelText: 'Phone',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.phone),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Location Field
                      TextFormField(
                        controller: _locationController,
                        decoration: const InputDecoration(
                          labelText: 'Location',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.location_on),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Role Dropdown
                      DropdownButtonFormField<String>(
                        value: _role,
                        decoration: const InputDecoration(
                          labelText: 'Role',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.badge),
                        ),
                        items: _roleOptions
                            .map((role) => DropdownMenuItem(
                                  value: role,
                                  child: Text(role),
                                ))
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _role = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      // Bio Field
                      TextFormField(
                        controller: _bioController,
                        decoration: const InputDecoration(
                          labelText: 'Bio',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.description),
                          alignLabelWithHint: true,
                        ),
                        maxLines: 4,
                      ),
                      const SizedBox(height: 32),

                      // Save Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _saveProfile,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Text('Save Changes'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
