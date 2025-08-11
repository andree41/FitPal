// lib/screen/create_event.dart
import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../../../models/event_model.dart';
import '../../../services/event_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CreateEventScreen extends StatefulWidget {
  final Map<String, dynamic>? community;
  final Map<String, dynamic>? eventToEdit;

  const CreateEventScreen({super.key, this.community, this.eventToEdit});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen>
    with SingleTickerProviderStateMixin {
  // Animation controller
  late AnimationController _animationController;

  // Form validation
  final _formKey = GlobalKey<FormState>();

  // Text controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();

  // Event basic details
  String _selectedSport = 'Basketball';
  String _gameFormat = 'Five-on-Five';
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = TimeOfDay.now();
  int _capacity = 12;

  // Event access settings
  String _activityAccess = 'Public'; // Public, Private, Community Only

  // Event additional settings
  String _skillLevel =
      'All Levels'; // All Levels, Beginner, Intermediate, Advanced
  String _activityType = 'Casual'; // Changed from 'Regular' to 'Casual'
  bool _isPaid = false;

  // Sport-specific formats
  final Map<String, List<String>> _sportFormats = {
    'Badminton': ['Singles', 'Doubles', 'Mixed Doubles'],
    'Basketball': ['Five-on-Five', 'Three-on-Three', 'One-on-One'],
    'Football': ['11-a-side', '7-a-side', '5-a-side'],
    'Volleyball': ['Indoor 6v6', 'Beach 2v2', 'Beach 4v4'],
    'Tennis': ['Singles', 'Doubles', 'Mixed Doubles'],
    'Table Tennis': ['Singles', 'Doubles'],
    'Swimming': ['Freestyle'],
    'Running': ['5K', '10K', 'Half Marathon', 'Marathon'],
    'Cycling': ['Road', 'Mountain', 'Track'],
    'Other': ['Custom']
  };

  // Event service
  final EventService _eventService = EventService();
  bool _isLoading = false;

  // Supabase client
  final SupabaseClient _supabase = Supabase.instance.client;

  // Add these variables for image handling
  File? _imageFile;
  String? _imageUrl;
  bool _isUploading = false;
  final ImagePicker _picker = ImagePicker();

  // Map of default sport images
  final Map<String, String> _defaultSportImages = {
    'Basketball':
        'https://ksfzbqmbipuudtanhhun.supabase.co/storage/v1/object/public/event-covers//basketball.jpg',
    'Football':
        'https://ksfzbqmbipuudtanhhun.supabase.co/storage/v1/object/public/event-covers//football.jpg',
    'Badminton':
        'https://ksfzbqmbipuudtanhhun.supabase.co/storage/v1/object/public/event-covers//badminton.jpg',
    'Volleyball':
        'https://ksfzbqmbipuudtanhhun.supabase.co/storage/v1/object/public/event-covers//volleyball.jpg',
    'Tennis':
        'https://ksfzbqmbipuudtanhhun.supabase.co/storage/v1/object/public/event-covers//tennis.jpg',
    'Table Tennis':
        'https://ksfzbqmbipuudtanhhun.supabase.co/storage/v1/object/public/event-covers//table_tennis.jpg',
    'Swimming':
        'https://ksfzbqmbipuudtanhhun.supabase.co/storage/v1/object/public/event-covers//swimming.jpg',
    'Running':
        'https://ksfzbqmbipuudtanhhun.supabase.co/storage/v1/object/public/event-covers//running.jpg',
    'Cycling':
        'https://ksfzbqmbipuudtanhhun.supabase.co/storage/v1/object/public/event-covers//cycling.jpg',
    'Other':
        'https://ksfzbqmbipuudtanhhun.supabase.co/storage/v1/object/public/event-covers//others.jpg',
  };

  // Add this variable for location loading state
  bool _isLoadingLocation = false;

  // Add these variables for location tracking
  double? _latitude;
  double? _longitude;
  DateTime? _locationDetectedAt;
  bool _isLocationTimedOut = false;

  // Default coordinates (possibly center of a city)
  static const double DEFAULT_LATITUDE = 3.1390; // Default for Kuala Lumpur
  static const double DEFAULT_LONGITUDE = 101.6869; // Default for Kuala Lumpur

  @override
  void initState() {
    super.initState();

    // Initialize animation controller
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    // If editing an existing event, populate the form including image
    if (widget.eventToEdit != null) {
      _populateFormWithEventData();

      // Set image URL if available
      if (widget.eventToEdit!['image'] != null) {
        _imageUrl = widget.eventToEdit!['image'];
      } else if (widget.eventToEdit!['image_url'] != null) {
        _imageUrl = widget.eventToEdit!['image_url'];
      }
    }
  }

  void _populateFormWithEventData() {
    final event = EventModel.fromJson(widget.eventToEdit!);

    _nameController.text = event.name;
    _descriptionController.text = event.description;
    _locationController.text = event.location;
    _priceController.text = event.price;

    setState(() {
      _selectedSport = event.sport;
      _gameFormat = event.gameFormat;
      _selectedDate = event.date;
      _selectedTime = event.time;
      _capacity = event.capacity;
      _activityAccess = event.activityAccess;
      _skillLevel = event.skillLevel;
      _activityType = event.activityType;
      _isPaid = event.isPaid;
      _latitude = event.latitude;
      _longitude = event.longitude;
      _locationDetectedAt = event.locationDetectedAt;
    });

    // Ensure game format is valid for the selected sport
    if (!_sportFormats.containsKey(_selectedSport) ||
        !_sportFormats[_selectedSport]!.contains(_gameFormat)) {
      _gameFormat = _sportFormats.containsKey(_selectedSport)
          ? _sportFormats[_selectedSport]![0]
          : _sportFormats['Other']![0];
    }

    // Handle legacy activity types for backward compatibility
    if (!['Competitive', 'Casual', 'Training', 'Social']
        .contains(_activityType)) {
      // Map old activity types to new ones
      switch (_activityType) {
        case 'Regular':
          _activityType = 'Casual';
          break;
        case 'Coaching':
          _activityType = 'Training';
          break;
        case 'Tournament':
          _activityType = 'Competitive';
          break;
        default:
          _activityType = 'Casual';
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    // Show iOS-style date picker
    showCupertinoModalPopup(
      context: context,
      builder: (BuildContext context) {
        return Container(
          height: 300,
          padding: const EdgeInsets.only(top: 6.0),
          margin: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          color: CupertinoColors.systemBackground.resolveFrom(context),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CupertinoButton(
                      child: const Text('Cancel'),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    CupertinoButton(
                      child: const Text('Done'),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const Divider(height: 0),
                Expanded(
                  child: CupertinoDatePicker(
                    initialDateTime: _selectedDate,
                    minimumDate: DateTime.now(),
                    maximumDate: DateTime.now().add(const Duration(days: 365)),
                    mode: CupertinoDatePickerMode.date,
                    onDateTimeChanged: (DateTime newDate) {
                      setState(() {
                        _selectedDate = newDate;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _selectTime(BuildContext context) async {
    // Show iOS-style time picker
    showCupertinoModalPopup(
      context: context,
      builder: (BuildContext context) {
        return Container(
          height: 300,
          padding: const EdgeInsets.only(top: 6.0),
          margin: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          color: CupertinoColors.systemBackground.resolveFrom(context),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CupertinoButton(
                      child: const Text('Cancel'),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    CupertinoButton(
                      child: const Text('Done'),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const Divider(height: 0),
                Expanded(
                  child: CupertinoDatePicker(
                    initialDateTime: DateTime(
                        2022, 1, 1, _selectedTime.hour, _selectedTime.minute),
                    mode: CupertinoDatePickerMode.time,
                    use24hFormat: false,
                    onDateTimeChanged: (DateTime newDateTime) {
                      setState(() {
                        _selectedTime = TimeOfDay(
                            hour: newDateTime.hour, minute: newDateTime.minute);
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleSportChange(String? value) {
    if (value != null && _sportFormats.containsKey(value)) {
      setState(() {
        _selectedSport = value;
        // Reset game format to first option of new sport
        _gameFormat = _sportFormats[value]![0];
      });
    }
  }

  // Method to pick image from gallery
  Future<void> _pickImageFromGallery() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 800,
      imageQuality: 85,
    );

    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
        _imageUrl = null; // Clear previous URL if any
      });
    }
  }

  // Method to take photo with camera
  Future<void> _takePhoto() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1200,
      maxHeight: 800,
      imageQuality: 85,
    );

    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
        _imageUrl = null; // Clear previous URL if any
      });
    }
  }

  // Method to use default sport image
  void _useDefaultSportImage() {
    setState(() {
      _imageFile = null;
      _imageUrl =
          _defaultSportImages[_selectedSport] ?? _defaultSportImages['Other'];
    });
  }

  // Method to show image source selection
  void _showImageSourceOptions() {
    showCupertinoModalPopup(
      context: context,
      builder: (BuildContext context) {
        return CupertinoActionSheet(
          title: const Text('Select Image Source'),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                _pickImageFromGallery();
              },
              child: const Text('Photo Gallery'),
            ),
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                _takePhoto();
              },
              child: const Text('Camera'),
            ),
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                _useDefaultSportImage();
              },
              child: const Text('Use Default Sport Image'),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('Cancel'),
          ),
        );
      },
    );
  }

  // Method to upload image to Supabase storage
  Future<String?> _uploadImageToStorage() async {
    if (_imageFile == null) {
      return _imageUrl; // Return existing URL if any
    }

    setState(() {
      _isUploading = true;
    });

    try {
      final String fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${_supabase.auth.currentUser!.id}.jpg';

      // Upload to Supabase storage
      final response = await _supabase.storage
          .from('event_covers')
          .upload(fileName, _imageFile!);

      // Get the public URL
      final String publicUrl =
          _supabase.storage.from('event_covers').getPublicUrl(fileName);

      return publicUrl;
    } catch (e) {
      debugPrint('Error uploading image: $e');
      return null;
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Handle image upload or default image
        String? imageUrl;

        if (_imageFile != null) {
          // Upload selected image
          imageUrl = await _uploadImageToStorage();
        } else if (_imageUrl != null) {
          // Use existing image URL
          imageUrl = _imageUrl;
        } else {
          // Use default sport image if no image was selected
          imageUrl = _defaultSportImages[_selectedSport] ??
              _defaultSportImages['Other'];
        }

        // If location coordinates are not set, use defaults
        if (_latitude == null || _longitude == null) {
          _latitude = DEFAULT_LATITUDE;
          _longitude = DEFAULT_LONGITUDE;
          _locationDetectedAt = DateTime.now();
        }

        // Create event object with image URL and location data
        final event = EventModel(
          id: widget.eventToEdit?['id']?.toString(),
          name: _nameController.text,
          sport: _selectedSport,
          gameFormat: _gameFormat,
          description: _descriptionController.text,
          location: _locationController.text,
          date: _selectedDate,
          time: _selectedTime,
          capacity: _capacity,
          activityAccess: _activityAccess,
          skillLevel: _skillLevel,
          activityType: _activityType,
          isPaid: _isPaid,
          price: _isPaid ? _priceController.text : '0',
          communityName: widget.community?['name'],
          createdBy: _supabase.auth.currentUser?.id,
          imageUrl: imageUrl,
          latitude: _latitude,
          longitude: _longitude,
          locationDetectedAt: _locationDetectedAt,
        );

        if (widget.eventToEdit != null) {
          // Update existing event
          await _eventService.updateEvent(event.id!, event);
        } else {
          // Create new event
          await _eventService.createEvent(event);
        }

        if (mounted) {
          Navigator.of(context).pop(true);
        }
      } catch (e) {
        _showErrorDialog('Error: ${e.toString()}');
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Error'),
          content: Text(message),
          actions: <Widget>[
            TextButton(
              child: const Text('OK'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Event'),
          content: const Text(
            'Are you sure you want to delete this event? This action cannot be undone.',
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('CANCEL'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('DELETE', style: TextStyle(color: Colors.red)),
              onPressed: () async {
                Navigator.of(context).pop();

                setState(() {
                  _isLoading = true;
                });

                try {
                  await _eventService
                      .deleteEvent(widget.eventToEdit!['id'].toString());
                  if (mounted) {
                    Navigator.of(context).pop({'deleted': true});
                  }
                } catch (e) {
                  _showErrorDialog(e.toString());
                } finally {
                  if (mounted) {
                    setState(() {
                      _isLoading = false;
                    });
                  }
                }
              },
            ),
          ],
        );
      },
    );
  }

  // Add this method to check location permissions
  Future<bool> _handleLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        _showErrorDialog(
          'Location services are disabled. Please enable the services',
        );
      }
      return false;
    }

    // Check for location permission
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) {
          _showErrorDialog('Location permissions are denied');
        }
        return false;
      }
    }

    // If permission is permanently denied, open settings
    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        _showErrorDialog(
          'Location permissions are permanently denied, we cannot request permissions. '
          'Please enable them in your app settings.',
        );
      }
      return false;
    }

    return true;
  }

  // Add this function to handle geolocator initialization errors
  Future<bool> _isGeolocatorAvailable() async {
    try {
      // Test if the plugin is available
      await Geolocator.isLocationServiceEnabled();
      return true;
    } catch (e) {
      debugPrint('Geolocator not available: $e');
      return false;
    }
  }

  // Modified getCurrentLocation method with timeout functionality
  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
      _isLocationTimedOut = false;
    });

    // Set up timeout
    Timer? timeoutTimer;
    timeoutTimer = Timer(const Duration(seconds: 3), () {
      if (_isLoadingLocation) {
        setState(() {
          _isLocationTimedOut = true;
          _isLoadingLocation = false;
          _latitude = DEFAULT_LATITUDE;
          _longitude = DEFAULT_LONGITUDE;
          _locationDetectedAt = DateTime.now();

          // Update location field with default coordinates
          _locationController.text =
              "Default Location (Location service timed out)";
        });
        debugPrint('Location detection timed out. Using default coordinates.');
      }
      timeoutTimer?.cancel();
    });

    try {
      // First check if the plugin is available
      final isAvailable = await _isGeolocatorAvailable();
      if (!isAvailable) {
        if (mounted) {
          _showErrorDialog(
            'Location services are not available on this device. Using default location.',
          );
          setState(() {
            _isLoadingLocation = false;
            _latitude = DEFAULT_LATITUDE;
            _longitude = DEFAULT_LONGITUDE;
            _locationDetectedAt = DateTime.now();
            _locationController.text = "Default Location";
          });
        }
        timeoutTimer.cancel();
        return;
      }

      // Proceed with the regular flow if geolocator is available
      final hasPermission = await _handleLocationPermission();
      if (!hasPermission) {
        setState(() {
          _isLoadingLocation = false;
          _latitude = DEFAULT_LATITUDE;
          _longitude = DEFAULT_LONGITUDE;
          _locationDetectedAt = DateTime.now();
          _locationController.text = "Default Location (No permission)";
        });
        timeoutTimer.cancel();
        return;
      }

      // Get current position with a timeout
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 2),
      ).catchError((error) {
        debugPrint('Error getting position: $error');
        if (mounted && !_isLocationTimedOut) {
          setState(() {
            _isLoadingLocation = false;
            _latitude = DEFAULT_LATITUDE;
            _longitude = DEFAULT_LONGITUDE;
            _locationDetectedAt = DateTime.now();
            _locationController.text = "Default Location (Error: $error)";
          });
        }
        return Position(
          longitude: DEFAULT_LONGITUDE,
          latitude: DEFAULT_LATITUDE,
          timestamp: DateTime.now(),
          accuracy: 0,
          altitude: 0,
          heading: 0,
          speed: 0,
          speedAccuracy: 0,
          altitudeAccuracy: 0,
          headingAccuracy: 0,
        );
      });

      // Cancel timeout since we got a result
      timeoutTimer.cancel();

      // Store the coordinates
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _locationDetectedAt = DateTime.now();
      });

      if (_isLocationTimedOut) {
        return; // Already handled by timeout
      }

      // Try to get a readable address from the coordinates
      try {
        final List<Placemark> placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        ).timeout(const Duration(seconds: 2));

        if (placemarks.isNotEmpty && mounted) {
          final Placemark place = placemarks.first;
          final String address = [
            place.street,
            place.subLocality,
            place.locality,
            place.postalCode,
            place.country,
          ]
              .where((element) => element != null && element.isNotEmpty)
              .join(', ');

          // Update the location field
          setState(() {
            _locationController.text = address;
            _isLoadingLocation = false;
          });

          debugPrint('Current location detected: $address');
        } else if (mounted) {
          // If we couldn't get a readable address, use coordinates
          final String coords =
              "${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}";
          setState(() {
            _locationController.text = coords;
            _isLoadingLocation = false;
          });
        }
      } catch (e) {
        debugPrint('Error getting placemark: $e');
        if (mounted) {
          // Use coordinates as the fallback
          final String coords =
              "${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}";
          setState(() {
            _locationController.text = coords;
            _isLoadingLocation = false;
          });
        }
      }
    } catch (e) {
      timeoutTimer.cancel();
      debugPrint('Error in location detection: $e');
      if (mounted && !_isLocationTimedOut) {
        _showErrorDialog('Failed to get current location: ${e.toString()}');
        setState(() {
          _isLoadingLocation = false;
          _latitude = DEFAULT_LATITUDE;
          _longitude = DEFAULT_LONGITUDE;
          _locationDetectedAt = DateTime.now();
          _locationController.text = "Default Location (Error)";
        });
      }
    }
  }

  // Widget to display the image preview
  Widget _buildImagePreview() {
    double imageHeight = 180;

    if (_imageFile != null) {
      // Show selected image from device
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          _imageFile!,
          width: double.infinity,
          height: imageHeight,
          fit: BoxFit.cover,
        ),
      );
    } else if (_imageUrl != null) {
      // Show image from URL (existing or default)
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          _imageUrl!,
          width: double.infinity,
          height: imageHeight,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              height: imageHeight,
              width: double.infinity,
              decoration: BoxDecoration(
                color: CupertinoColors.systemGrey6,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(child: CupertinoActivityIndicator()),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return _defaultImagePlaceholder(imageHeight);
          },
        ),
      );
    } else {
      // Show default placeholder
      return _defaultImagePlaceholder(imageHeight);
    }
  }

  // Default image placeholder widget
  Widget _defaultImagePlaceholder(double height) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: CupertinoColors.systemGrey6.resolveFrom(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            CupertinoIcons.photo,
            size: 50,
            color: CupertinoColors.systemGrey.withOpacity(0.5),
          ),
          const SizedBox(height: 12),
          Text(
            'Tap to add event cover photo',
            style: TextStyle(
              color: CupertinoColors.systemGrey,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // Replace the existing location form field in the "Event Details" section
  Widget _buildLocationField() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
      child: Row(
        children: [
          const Icon(
            CupertinoIcons.location,
            color: CupertinoColors.systemGrey,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Location',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: CupertinoTextField(
                        controller: _locationController,
                        placeholder: 'Enter location or auto-detect',
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 8),
                        decoration: BoxDecoration(
                          color:
                              CupertinoColors.systemGrey6.resolveFrom(context),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _isLoadingLocation ? null : _getCurrentLocation,
                      child: Container(
                        decoration: BoxDecoration(
                          color: CupertinoColors.activeBlue,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.all(10),
                        child: _isLoadingLocation
                            ? const CupertinoActivityIndicator(
                                color: CupertinoColors.white)
                            : const Icon(
                                CupertinoIcons.location_fill,
                                color: CupertinoColors.white,
                                size: 20,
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

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.eventToEdit != null;

    return Scaffold(
      backgroundColor:
          CupertinoColors.systemGroupedBackground.resolveFrom(context),
      appBar: AppBar(
        centerTitle: true,
        elevation: 0,
        backgroundColor: CupertinoColors.systemBackground.resolveFrom(context),
        title: Text(
          isEditing ? 'Edit Event' : 'Create New Event',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (isEditing)
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: const Icon(
                CupertinoIcons.delete,
                color: CupertinoColors.destructiveRed,
              ),
              onPressed: () => _confirmDelete(),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CupertinoActivityIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),

                        // Add Cover Image Section
                        _buildSectionHeader('Cover Image'),
                        GestureDetector(
                          onTap: _isUploading ? null : _showImageSourceOptions,
                          child: Stack(
                            children: [
                              _buildImagePreview(),
                              Positioned(
                                bottom: 12,
                                right: 12,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: CupertinoColors.activeBlue,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.2),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  padding: const EdgeInsets.all(8),
                                  child: const Icon(
                                    CupertinoIcons.camera,
                                    color: CupertinoColors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                              if (_isUploading)
                                Container(
                                  width: double.infinity,
                                  height: 180,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.5),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Center(
                                    child: CupertinoActivityIndicator(
                                        color: CupertinoColors.white),
                                  ),
                                ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Basic event information section
                        _buildSectionHeader('Basic Information'),
                        _buildCard([
                          _buildFormField(
                            controller: _nameController,
                            label: 'Event Name',
                            placeholder: 'Enter event name',
                            icon:
                                const Icon(CupertinoIcons.calendar_badge_plus),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter an event name';
                              }
                              return null;
                            },
                          ),
                          const Divider(height: 1),
                          _buildDropdownField(
                            label: 'Sport',
                            value: _selectedSport,
                            items: _sportFormats.keys.toList(),
                            icon: const Icon(CupertinoIcons.sportscourt),
                            onChanged: _handleSportChange,
                          ),
                          const Divider(height: 1),
                          _buildDropdownField(
                            label: 'Game Format',
                            value: _gameFormat,
                            items: _sportFormats[_selectedSport]!,
                            icon: const Icon(CupertinoIcons.gear),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _gameFormat = value;
                                });
                              }
                            },
                          ),
                          const Divider(height: 1),
                          _buildFormField(
                            controller: _descriptionController,
                            label: 'Description',
                            placeholder: 'Describe your event',
                            icon: const Icon(CupertinoIcons.doc_text),
                            maxLines: 3,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter a description';
                              }
                              return null;
                            },
                          ),
                        ]),

                        const SizedBox(height: 24),

                        // Event details section
                        _buildSectionHeader('Event Details'),
                        _buildCard([
                          // Replace the location form field with our custom one
                          _buildLocationField(),
                          const Divider(height: 1),
                          _buildTappableField(
                            label: 'Date',
                            value: DateFormat('EEE, MMM d, yyyy')
                                .format(_selectedDate),
                            icon: const Icon(CupertinoIcons.calendar),
                            onTap: () => _selectDate(context),
                          ),
                          const Divider(height: 1),
                          _buildTappableField(
                            label: 'Time',
                            value: _selectedTime.format(context),
                            icon: const Icon(CupertinoIcons.time),
                            onTap: () => _selectTime(context),
                          ),
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            child: Row(
                              children: [
                                const Icon(
                                  CupertinoIcons.person_2,
                                  size: 24,
                                  color: CupertinoColors.systemGrey,
                                ),
                                const SizedBox(width: 12),
                                const Text(
                                  'Capacity:',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Expanded(
                                  child: CupertinoSlider(
                                    value: _capacity.toDouble(),
                                    min: 2,
                                    max: 100,
                                    divisions: 49,
                                    onChanged: (double value) {
                                      setState(() {
                                        _capacity = value.round();
                                      });
                                    },
                                  ),
                                ),
                                Container(
                                  width: 40,
                                  height: 30,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: CupertinoColors.systemGrey6
                                        .resolveFrom(context),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '$_capacity',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ]),

                        const SizedBox(height: 24),

                        // Payment settings
                        _buildSectionHeader('Payment Settings'),
                        _buildCard([
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      CupertinoIcons.money_dollar_circle,
                                      color: CupertinoColors.systemGrey,
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'Paid Event',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                CupertinoSwitch(
                                  value: _isPaid,
                                  onChanged: (bool value) {
                                    setState(() {
                                      _isPaid = value;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                          if (_isPaid) ...[
                            const Divider(height: 1),
                            _buildFormField(
                              controller: _priceController,
                              label: 'Price',
                              placeholder: '0.00',
                              prefix: const Text('\$ '),
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d*\.?\d{0,2}')),
                              ],
                              validator: (value) {
                                if (_isPaid &&
                                    (value == null || value.isEmpty)) {
                                  return 'Please enter a price';
                                }
                                return null;
                              },
                            ),
                          ],
                        ]),

                        const SizedBox(height: 24),

                        // Access Settings
                        _buildSectionHeader('Access Settings'),
                        _buildCard([
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      CupertinoIcons.lock,
                                      color: CupertinoColors.systemGrey,
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'Who can join:',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _buildSegmentedControl(
                                  groupValue: _activityAccess,
                                  children: widget.community != null
                                      ? {
                                          'Public': const Text('Public'),
                                          'Private': const Text('Private'),
                                          'Community Only':
                                              const Text('Community'),
                                        }
                                      : {
                                          'Public': const Text('Public'),
                                          'Private': const Text('Private'),
                                        },
                                  onValueChanged: (value) {
                                    setState(() {
                                      _activityAccess = value!;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ]),

                        const SizedBox(height: 24),

                        // Skill level
                        _buildSectionHeader('Skill Level & Type'),
                        _buildCard([
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      CupertinoIcons.star,
                                      color: CupertinoColors.systemGrey,
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'Skill Level:',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _buildSegmentedControl(
                                  groupValue: _skillLevel,
                                  children: {
                                    'All Levels': const Text('All'),
                                    'Beginner': const Text('Beginner'),
                                    'Intermediate': const Text('Intermediate'),
                                    'Advanced': const Text('Advanced'),
                                  },
                                  onValueChanged: (value) {
                                    setState(() {
                                      _skillLevel = value!;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      CupertinoIcons.tag,
                                      color: CupertinoColors.systemGrey,
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'Activity Type:',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _buildSegmentedControl(
                                  groupValue: _activityType,
                                  children: {
                                    'Competitive': const Text('Competitive'),
                                    'Casual': const Text('Casual'),
                                    'Training': const Text('Training'),
                                    'Social': const Text('Social'),
                                  },
                                  onValueChanged: (value) {
                                    setState(() {
                                      _activityType = value!;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ]),

                        const SizedBox(height: 32),

                        // Submit button
                        Padding(
                          padding: const EdgeInsets.only(bottom: 32.0),
                          child: SizedBox(
                            width: double.infinity,
                            child: CupertinoButton(
                              color: CupertinoColors.activeBlue,
                              borderRadius: BorderRadius.circular(12),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              onPressed: _submitForm,
                              child: Text(
                                isEditing ? 'Update Event' : 'Create Event',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  // Helper widget methods for consistent UI components
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 16.0, bottom: 8.0),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: CupertinoColors.systemGrey.resolveFrom(context),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: CupertinoColors.systemBackground.resolveFrom(context),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: children,
        ),
      ),
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required String placeholder,
    Icon? icon,
    Widget? prefix,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    required String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
      child: Row(
        children: [
          if (icon != null) ...[
            icon,
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                CupertinoTextField(
                  controller: controller,
                  placeholder: placeholder,
                  prefix: prefix,
                  maxLines: maxLines,
                  keyboardType: keyboardType,
                  inputFormatters: inputFormatters,
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                  decoration: BoxDecoration(
                    color: CupertinoColors.systemGrey6.resolveFrom(context),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTappableField({
    required String label,
    required String value,
    required Icon icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
        child: Row(
          children: [
            icon,
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: CupertinoColors.label.resolveFrom(context),
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            const Spacer(),
            const Icon(
              CupertinoIcons.chevron_right,
              size: 18,
              color: CupertinoColors.systemGrey2,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required Icon icon,
    required void Function(String?) onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  decoration: BoxDecoration(
                    color: CupertinoColors.systemGrey6.resolveFrom(context),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: value,
                      isExpanded: true,
                      icon: const Icon(CupertinoIcons.chevron_down),
                      style: TextStyle(
                        color: CupertinoColors.label.resolveFrom(context),
                        fontSize: 15,
                      ),
                      items: items.map((String item) {
                        return DropdownMenuItem(
                          value: item,
                          child: Text(item),
                        );
                      }).toList(),
                      onChanged: onChanged,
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

  Widget _buildSegmentedControl({
    required String groupValue,
    required Map<String, Widget> children,
    required ValueChanged<String?> onValueChanged,
  }) {
    return CupertinoSlidingSegmentedControl<String>(
      groupValue: groupValue,
      children: children,
      thumbColor: CupertinoColors.activeBlue,
      backgroundColor: CupertinoColors.systemGrey5.resolveFrom(context),
      onValueChanged: onValueChanged,
    );
  }
}
