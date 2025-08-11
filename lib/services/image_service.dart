import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class ImageService {
  final supabase = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();

  // Capture image from camera
  Future<File?> takePhoto() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );

      if (photo == null) return null;
      return File(photo.path);
    } catch (e) {
      debugPrint('Error taking photo: $e');
      return null;
    }
  }

  // Pick image from gallery
  Future<File?> pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image == null) return null;
      return File(image.path);
    } catch (e) {
      debugPrint('Error picking image: $e');
      return null;
    }
  }

  // Upload image to Supabase storage
  Future<String?> uploadProfileImage(File imageFile) async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Create unique filename
      final String fileExtension = path.extension(imageFile.path);
      final String fileName = '${const Uuid().v4()}$fileExtension';

      // Upload to Supabase storage
      final String filePath = 'profile_images/${user.id}/$fileName';

      await supabase.storage.from('avatars').upload(filePath, imageFile);

      // Get public URL
      final String imageUrl =
          supabase.storage.from('avatars').getPublicUrl(filePath);

      debugPrint('Image uploaded: $imageUrl');
      return imageUrl;
    } catch (e) {
      debugPrint('Error uploading image: $e');
      return null;
    }
  }

  // Delete profile image from storage
  Future<bool> deleteProfileImage(String imageUrl) async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return false;

      // Extract the path from the URL
      // The URL format is typically like:
      // https://[project-ref].supabase.co/storage/v1/object/public/avatars/[path]
      final uri = Uri.parse(imageUrl);
      final pathSegments = uri.pathSegments;

      // Find the index of 'avatars' in the path
      final int avatarsIndex = pathSegments.indexOf('avatars');
      if (avatarsIndex == -1 || avatarsIndex + 1 >= pathSegments.length) {
        return false;
      }

      // Get the path after 'avatars'
      final String storagePath =
          pathSegments.sublist(avatarsIndex + 1).join('/');

      // Delete from storage
      await supabase.storage.from('avatars').remove([storagePath]);

      return true;
    } catch (e) {
      debugPrint('Error deleting image: $e');
      return false;
    }
  }
}
