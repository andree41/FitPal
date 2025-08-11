import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:sport_community_finder/services/community_service.dart';
import 'package:location/location.dart' as loc;
import 'package:geocoding/geocoding.dart';
import 'dart:async';

class CreateCommunityScreen extends StatefulWidget {
  // Add a callback function parameter
  final Function(Map<String, dynamic>)? onCommunityCreated;
  // Add community parameter for editing mode
  final Map<String, dynamic>? community;
  // Add callback for deletion
  final Function(String)? onCommunityDeleted;

  const CreateCommunityScreen({
    super.key,
    this.onCommunityCreated,
    this.community,
    this.onCommunityDeleted,
  });

  @override
  State<CreateCommunityScreen> createState() => _CreateCommunityScreenState();
}

class _CreateCommunityScreenState extends State<CreateCommunityScreen> {
  // Form controllers and keys
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _rulesController = TextEditingController();
  final loc.Location _location = loc.Location();
  bool _isFetchingLocation = false;
  String _locationError = '';

  // Add variables to store detected coordinates
  double? _detectedLatitude;
  double? _detectedLongitude;

  // Selected category
  String _selectedCategory = 'Basketball';

  // List of available categories
  final List<String> _categories = [
    'Basketball',
    'Soccer',
    'Tennis',
    'Running',
    'Cycling',
    'Swimming',
    'Volleyball',
    'Yoga',
    'Hiking',
    'Golf',
    'Other',
  ];

  // Community options
  bool _isPrivate = false;
  bool _requiresApproval = false;
  bool _allowsEvents = true;

  // Loading states
  bool _isCreating = false;
  bool _isDeleting = false;
  String? _errorMessage;

  // Flag to determine if we're in edit mode
  bool get _isEditMode => widget.community != null;

  // Category-specific default images
  final Map<String, String> _categoryDefaultImages = {
    'Basketball':
        'https://images.unsplash.com/photo-1518407613690-d9fc990e795f?q=80&w=2070',
    'Soccer':
        'https://images.unsplash.com/photo-1560272564-c83b66b1ad12?q=80&w=2070',
    'Tennis':
        'https://images.unsplash.com/photo-1595435934249-5df7ed86e1c0?q=80&w=2070',
    'Running':
        'https://images.unsplash.com/photo-1571008887538-b36bb32f4571?q=80&w=2070',
    'Cycling':
        'https://images.unsplash.com/photo-1541625602330-2277a4c46182?q=80&w=2070',
    'Swimming':
        'https://images.unsplash.com/photo-1576610616656-d3aa5d1f4534?q=80&w=2070',
    'Volleyball':
        'https://images.unsplash.com/photo-1612872087720-bb876e2e67d1?q=80&w=2070',
    'Yoga':
        'https://images.unsplash.com/photo-1506126613408-eca07ce68773?q=80&w=2070',
    'Hiking':
        'https://images.unsplash.com/photo-1551632811-561732d1e306?q=80&w=2070',
    'Golf':
        'https://images.unsplash.com/photo-1535131749006-b7d58e7ffca0?q=80&w=2070',
    'Other':
        'https://images.unsplash.com/photo-1517649763962-0c623066013b?q=80&w=2070',
  };

  // Dummy image selection (in a real app, you'd use image_picker)
  String? _selectedImageURL;
  final List<String> _sampleImages = [
    'https://images.unsplash.com/photo-1546519638-68e109498ffc?q=80&w=2070',
    'https://images.unsplash.com/photo-1552674605-db6ffd4facb5?q=80&w=2070',
    'https://images.unsplash.com/photo-1579952363873-27f3bade9f55?q=80&w=2070',
    'https://images.unsplash.com/photo-1595435934249-5df7ed86e1c0?q=80&w=2070',
    'https://images.unsplash.com/photo-1599447421416-3414985e6928?q=80&w=2070',
  ];

  // Add a preview toggle
  bool _showListPreview = false;

  // Community service instance
  final CommunityService _communityService = CommunityService();

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _rulesController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Populate the form if in edit mode
    if (_isEditMode) {
      _populateForm();
    }
  }

  // Populate form with existing community data
  void _populateForm() {
    final community = widget.community!;
    _nameController.text = community['name'] ?? '';
    _descriptionController.text = community['description'] ?? '';
    _locationController.text = community['location'] ?? '';
    _rulesController.text = community['rules'] ?? '';

    if (community['category'] != null &&
        _categories.contains(community['category'])) {
      _selectedCategory = community['category'];
    }

    _selectedImageURL = community['image'];

    _isPrivate = community['is_private'] ?? false;
    _requiresApproval = community['requires_approval'] ?? false;
    _allowsEvents = community['allows_events'] ?? true;
  }

  // Submit form (create or update)
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      setState(() {
        _isCreating = true;
        _errorMessage = null;
      });

      // If no image is selected, use the default one for the category
      final imageUrl =
          _selectedImageURL ?? _categoryDefaultImages[_selectedCategory];

      // Prepare community data - ensure we're using latitude and longitude fields only
      final communityData = {
        'name': _nameController.text.trim(),
        'category': _selectedCategory,
        'description': _descriptionController.text.trim(),
        'location': _locationController.text.trim(),
        'rules': _rulesController.text.trim(),
        'image': imageUrl,
        'is_private': _isPrivate,
        'requires_approval': _requiresApproval,
        'allows_events': _allowsEvents,
        // Use latitude and longitude directly instead of coordinates
        'latitude': _detectedLatitude,
        'longitude': _detectedLongitude,
        'location_detected_at':
            _detectedLatitude != null ? DateTime.now().toIso8601String() : null,
      };

      Map<String, dynamic> resultCommunity;

      if (_isEditMode) {
        // Update existing community
        resultCommunity = await _communityService.updateCommunity(
          widget.community!['id'],
          communityData,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Community updated successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        // Create new community
        resultCommunity =
            await _communityService.createCommunity(communityData);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Community created successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }

      // Call the callback if provided
      if (mounted && widget.onCommunityCreated != null) {
        widget.onCommunityCreated!(resultCommunity);
      }

      // Navigate back with data
      if (mounted) {
        Navigator.of(context).pop(resultCommunity);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Failed to ${_isEditMode ? 'update' : 'create'} community: ${e.toString()}';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_errorMessage!),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCreating = false;
        });
      }
    }
  }

  Future<void> _fetchCurrentLocation() async {
    setState(() {
      _isFetchingLocation = true;
      _locationError = '';
    });

    // Create a timeout for location fetching (3 seconds)
    bool timeoutReached = false;
    Timer(const Duration(seconds: 3), () {
      if (_isFetchingLocation) {
        timeoutReached = true;
        // Set default coordinates for timeout case
        _detectedLatitude = 3.1319;
        _detectedLongitude = 101.6841;

        setState(() {
          _locationController.text = 'Default Location';
          _locationError =
              'Location detection timed out. Using default location.';
          _isFetchingLocation = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Location detection timed out. Using default location.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    });

    try {
      // Check if location service is enabled
      bool serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location.requestService();
        if (!serviceEnabled) {
          setState(() {
            _detectedLatitude = 0.0; // Default coordinates
            _detectedLongitude = 0.0;
            _locationController.text = 'Default Location';
            _locationError =
                'Location services are disabled. Using default location.';
            _isFetchingLocation = false;
          });
          return;
        }
      }

      // Check and request permission
      loc.PermissionStatus permission = await _location.hasPermission();
      if (permission == loc.PermissionStatus.denied) {
        permission = await _location.requestPermission();
        if (permission != loc.PermissionStatus.granted) {
          setState(() {
            _detectedLatitude = 0.0; // Default coordinates
            _detectedLongitude = 0.0;
            _locationController.text = 'Default Location';
            _locationError =
                'Location permission denied. Using default location.';
            _isFetchingLocation = false;
          });
          return;
        }
      }

      // Get current location with a shorter timeout
      final loc.LocationData locationData =
          await _location.getLocation().timeout(
        const Duration(seconds: 2),
        onTimeout: () {
          // This will throw a TimeoutException which will be caught below
          throw TimeoutException('Location fetching timed out');
        },
      );

      if (timeoutReached) {
        // If the timeout callback already executed, don't continue processing
        return;
      }

      if (locationData.latitude == null || locationData.longitude == null) {
        setState(() {
          _detectedLatitude = 0.0; // Default coordinates
          _detectedLongitude = 0.0;
          _locationController.text = 'Default Location';
          _locationError =
              'Could not get your location. Using default location.';
          _isFetchingLocation = false;
        });
        return;
      }

      // Store coordinates for database - this is the primary goal
      _detectedLatitude = locationData.latitude;
      _detectedLongitude = locationData.longitude;

      // Update the location text field with coordinates first
      String locationText =
          'Location (${_detectedLatitude!.toStringAsFixed(4)}, ${_detectedLongitude!.toStringAsFixed(4)})';
      setState(() {
        _locationController.text = locationText;
      });

      // Show immediate success for coordinates
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location coordinates detected successfully'),
          backgroundColor: CupertinoColors.activeGreen,
          duration: Duration(seconds: 1),
        ),
      );

      // Try to get the address from coordinates in the background
      try {
        final placemarks = await placemarkFromCoordinates(
          _detectedLatitude!,
          _detectedLongitude!,
        ).timeout(const Duration(seconds: 2));

        if (!mounted || timeoutReached) return;

        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          final List<String> addressComponents = [];

          // Build a meaningful address
          if (place.locality != null && place.locality!.isNotEmpty) {
            addressComponents.add(place.locality!);
          }

          if (place.administrativeArea != null &&
              place.administrativeArea!.isNotEmpty) {
            addressComponents.add(place.administrativeArea!);
          }

          if (place.country != null && place.country!.isNotEmpty) {
            addressComponents.add(place.country!);
          }

          final address = addressComponents.join(', ');

          if (address.isNotEmpty) {
            setState(() {
              _locationController.text = address;
            });

            // Show success message for address resolution
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Address resolved successfully'),
                backgroundColor: CupertinoColors.activeGreen,
              ),
            );
          }
        }
      } catch (geocodingError) {
        debugPrint('Geocoding error: $geocodingError');
        // We already have coordinates, so this is not a critical error
        // No need to update UI as we already have coordinates in the field
      }
    } catch (e) {
      if (e is TimeoutException) {
        // Handle timeout specifically
        if (!timeoutReached) {
          setState(() {
            _detectedLatitude = 0.0; // Default coordinates
            _detectedLongitude = 0.0;
            _locationController.text = 'Default Location';
            _locationError =
                'Location detection timed out. Using default location.';
          });
        }
      } else {
        setState(() {
          _detectedLatitude = 0.0; // Default coordinates
          _detectedLongitude = 0.0;
          _locationController.text = 'Default Location';
          _locationError = 'Error detecting location: ${e.toString()}';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Location detection failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
        debugPrint('Location error: $e');
      }
    } finally {
      if (mounted && _isFetchingLocation) {
        setState(() {
          _isFetchingLocation = false;
        });
      }
    }
  }

  // Delete community
  Future<void> _deleteCommunity() async {
    if (!_isEditMode) return;

    // Show confirmation dialog
    final shouldDelete = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Community'),
            content: const Text(
                'Are you sure you want to delete this community? This action cannot be undone.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('CANCEL'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('DELETE'),
              ),
            ],
          ),
        ) ??
        false;

    if (!shouldDelete) return;

    try {
      setState(() {
        _isDeleting = true;
        _errorMessage = null;
      });

      await _communityService.deleteCommunity(widget.community!['id']);

      // Call the deletion callback if provided
      if (mounted && widget.onCommunityDeleted != null) {
        widget.onCommunityDeleted!(widget.community!['id']);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Community deleted successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to delete community: ${e.toString()}';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_errorMessage!),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CupertinoColors.systemBackground,
      appBar: AppBar(
        backgroundColor: CupertinoColors.systemBackground,
        elevation: 0,
        centerTitle: true,
        title: Text(
          _isEditMode ? 'Edit Community' : 'Create Community',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 17,
            letterSpacing: -0.5,
          ),
        ),
        iconTheme: const IconThemeData(color: CupertinoColors.activeBlue),
        actions: [
          // Show delete button in edit mode
          if (_isEditMode)
            IconButton(
              onPressed: _isDeleting ? null : _deleteCommunity,
              icon: _isDeleting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CupertinoActivityIndicator(),
                    )
                  : const Icon(CupertinoIcons.delete,
                      color: CupertinoColors.destructiveRed),
              tooltip: 'Delete Community',
            ),
          // Add preview toggle button
          IconButton(
            icon: Icon(
                _showListPreview
                    ? CupertinoIcons.eye_slash
                    : CupertinoIcons.eye,
                color: CupertinoColors.activeBlue),
            tooltip: _showListPreview ? 'Hide Preview' : 'Show Preview',
            onPressed: () {
              setState(() {
                _showListPreview = !_showListPreview;
              });
            },
          ),
          TextButton(
            onPressed: _isCreating ? null : _submitForm,
            child: _isCreating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CupertinoActivityIndicator(),
                  )
                : Text(
                    _isEditMode ? 'Save' : 'Create',
                    style: const TextStyle(
                      color: CupertinoColors.activeBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Error message banner if error occurs
              if (_errorMessage != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: CupertinoColors.systemRed.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: CupertinoColors.systemRed,
                      fontSize: 14,
                    ),
                  ),
                ),

              // Preview how it will look in a list (conditionally shown)
              if (_showListPreview) _buildListItemPreview(),

              // Image preview/selector
              _buildImageSelector(),

              const SizedBox(height: 24),

              // Community name
              _buildTextField(
                controller: _nameController,
                label: 'Community Name',
                placeholder: 'e.g., Downtown Basketball Club',
                icon: CupertinoIcons.group,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a community name';
                  }
                  if (value.length < 4) {
                    return 'Name must be at least 4 characters';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // Category dropdown
              _buildDropdownField(),

              const SizedBox(height: 20),

              // Description
              _buildTextField(
                controller: _descriptionController,
                label: 'Description',
                placeholder: 'Tell people what your community is about',
                icon: CupertinoIcons.doc_text,
                maxLines: 4,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please provide a description';
                  }
                  if (value.length < 20) {
                    return 'Description should be at least 20 characters';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // Community Rules
              _buildTextField(
                controller: _rulesController,
                label: 'Community Rules',
                placeholder: 'Set guidelines for your community members',
                icon: CupertinoIcons.checkmark_shield,
                maxLines: 4,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please provide community rules';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // Location with auto-detect button
              _buildTextField(
                controller: _locationController,
                label: 'Location',
                placeholder: 'e.g., Central Park, New York',
                icon: CupertinoIcons.location,
                isLocationField: true, // Set to true for location field
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a location';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 30),

              // Divider with "Community Settings" label
              _buildSectionHeader('Community Settings'),

              const SizedBox(height: 16),

              // Privacy settings
              _buildSwitchTile(
                title: 'Private Community',
                subtitle: 'Only visible to members',
                value: _isPrivate,
                onChanged: (value) {
                  setState(() {
                    _isPrivate = value;
                  });
                },
                icon: CupertinoIcons.lock,
              ),

              const SizedBox(height: 8),

              // Approval settings
              _buildSwitchTile(
                title: 'Require Approval',
                subtitle: 'Approve new members before they join',
                value: _requiresApproval,
                onChanged: (value) {
                  setState(() {
                    _requiresApproval = value;
                  });
                },
                icon: CupertinoIcons.person_crop_circle_badge_checkmark,
              ),

              const SizedBox(height: 8),

              // Event settings
              _buildSwitchTile(
                title: 'Allow Events',
                subtitle: 'Let members create events',
                value: _allowsEvents,
                onChanged: (value) {
                  setState(() {
                    _allowsEvents = value;
                  });
                },
                icon: CupertinoIcons.calendar,
              ),

              const SizedBox(height: 40),

              // Create/Update button
              _buildPrimaryButton(
                onPressed: _isCreating ? null : _submitForm,
                text: _isEditMode ? 'Save Changes' : 'Create Community',
                isLoading: _isCreating,
              ),

              // Delete button (only in edit mode)
              if (_isEditMode) ...[
                const SizedBox(height: 16),
                _buildDeleteButton(),
              ],

              // Add organizer info section
              if (_isEditMode) ...[
                const SizedBox(height: 24),
                _buildOrganizerInfoSection(),
              ],

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // Preview of how the community will look in a list
  Widget _buildListItemPreview() {
    // If no image is selected, show the default one for the selected category
    final displayImageUrl =
        _selectedImageURL ?? _categoryDefaultImages[_selectedCategory];

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: CupertinoColors.systemBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: CupertinoColors.systemGrey5,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: CupertinoColors.systemGrey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Preview header
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Preview',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.secondaryLabel,
              ),
            ),
          ),
          const Divider(height: 1),

          // Community card preview
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Community image
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    displayImageUrl!,
                    height: 80,
                    width: 80,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),

                // Community info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nameController.text.isEmpty
                            ? 'Community Name'
                            : _nameController.text,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color:
                                  CupertinoColors.systemBlue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _selectedCategory,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: CupertinoColors.systemBlue,
                              ),
                            ),
                          ),
                          if (_isPrivate) ...[
                            const SizedBox(width: 6),
                            const Icon(
                              CupertinoIcons.lock_fill,
                              size: 12,
                              color: CupertinoColors.systemGrey,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _locationController.text.isEmpty
                            ? 'Location'
                            : _locationController.text,
                        style: const TextStyle(
                          fontSize: 13,
                          color: CupertinoColors.systemGrey,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _descriptionController.text.isEmpty
                            ? 'Community description will appear here...'
                            : _descriptionController.text,
                        style: const TextStyle(
                          fontSize: 13,
                          color: CupertinoColors.secondaryLabel,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Image selector widget with iOS style
  Widget _buildImageSelector() {
    // If no image is selected, show the default one for the selected category
    final displayImageUrl =
        _selectedImageURL ?? _categoryDefaultImages[_selectedCategory];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Cover Image',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.label,
                letterSpacing: -0.5,
              ),
            ),
            if (_selectedImageURL != null)
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () {
                  setState(() {
                    _selectedImageURL = null;
                  });
                },
                child: Text(
                  'Use Default',
                  style: TextStyle(
                    fontSize: 14,
                    color: CupertinoColors.activeBlue,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),

        // Selected image preview with rounded corners
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              Image.network(
                displayImageUrl!,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.center,
                      colors: [
                        Colors.black.withOpacity(0.4),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 12,
                right: 12,
                child: GestureDetector(
                  onTap: _showImagePicker,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: CupertinoColors.systemBackground.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: CupertinoColors.systemGrey5,
                        width: 0.5,
                      ),
                    ),
                    child: Icon(
                      CupertinoIcons.photo_camera,
                      color: CupertinoColors.activeBlue,
                      size: 18,
                    ),
                  ),
                ),
              ),
              if (_selectedImageURL == null)
                Positioned(
                  bottom: 12,
                  left: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: CupertinoColors.systemBackground.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: CupertinoColors.systemGrey5,
                        width: 0.5,
                      ),
                    ),
                    child: const Text(
                      'Default Image',
                      style: TextStyle(
                        color: CupertinoColors.label,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        Text(
          _selectedImageURL == null
              ? 'Auto-selected based on category. Tap camera icon to change.'
              : 'Choose an image that represents your community.',
          style: const TextStyle(
            color: CupertinoColors.secondaryLabel,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  // Show image picker dialog
  void _showImagePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: CupertinoColors.systemBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Select Image',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      child: const Text('Close'),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: _sampleImages.length,
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedImageURL = _sampleImages[index];
                        });
                        Navigator.pop(context);
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          _sampleImages[index],
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Custom text field with iOS style
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String placeholder,
    required IconData icon,
    int maxLines = 1,
    required String? Function(String?) validator,
    bool isLocationField = false, // Add this parameter
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: CupertinoColors.secondaryLabel,
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          validator: validator,
          style: const TextStyle(fontSize: 16),
          decoration: InputDecoration(
            hintText: placeholder,
            hintStyle: const TextStyle(
              color: CupertinoColors.systemGrey,
              fontSize: 16,
            ),
            prefixIcon: Icon(
              icon,
              color: CupertinoColors.systemGrey,
              size: 20,
            ),
            // Add location button if this is the location field
            suffixIcon: isLocationField
                ? IconButton(
                    icon: _isFetchingLocation
                        ? const CupertinoActivityIndicator()
                        : const Icon(
                            CupertinoIcons.location_circle_fill,
                            color: CupertinoColors.activeBlue,
                          ),
                    onPressed:
                        _isFetchingLocation ? null : _fetchCurrentLocation,
                    tooltip: 'Detect current location',
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 16,
              horizontal: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: CupertinoColors.systemGrey4,
                width: 0.5,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: CupertinoColors.systemGrey4,
                width: 0.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: CupertinoColors.activeBlue,
                width: 1.5,
              ),
            ),
            filled: true,
            fillColor: CupertinoColors.systemGrey6,
          ),
        ),
        // Show location error if there is one
        if (isLocationField && _locationError.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8.0, left: 4.0),
            child: Text(
              _locationError,
              style: const TextStyle(
                color: CupertinoColors.systemRed,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }

  // Custom dropdown field with iOS style
  Widget _buildDropdownField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'Category',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: CupertinoColors.secondaryLabel,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: CupertinoColors.systemGrey6,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: CupertinoColors.systemGrey4,
              width: 0.5,
            ),
          ),
          child: DropdownButtonFormField<String>(
            value: _selectedCategory,
            icon: const Icon(CupertinoIcons.chevron_down, size: 16),
            decoration: InputDecoration(
              prefixIcon: const Icon(
                CupertinoIcons.tag,
                color: CupertinoColors.systemGrey,
                size: 20,
              ),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 16,
                horizontal: 12,
              ),
              border: InputBorder.none,
            ),
            style: const TextStyle(
              color: CupertinoColors.label,
              fontSize: 16,
            ),
            dropdownColor: CupertinoColors.systemBackground,
            borderRadius: BorderRadius.circular(10),
            items: _categories.map((String category) {
              return DropdownMenuItem<String>(
                value: category,
                child: Text(category),
              );
            }).toList(),
            onChanged: (String? value) {
              if (value != null) {
                setState(() {
                  _selectedCategory = value;
                  // Update preview if using default images
                  if (_selectedImageURL == null) {
                    // Force UI refresh to show the new default image
                    setState(() {});
                  }
                });
              }
            },
          ),
        ),
      ],
    );
  }

  // Custom section header
  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        const SizedBox(width: 4),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: CupertinoColors.secondaryLabel,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Divider(
            color: CupertinoColors.systemGrey5,
            thickness: 0.5,
          ),
        ),
      ],
    );
  }

  // Custom switch tile with iOS style
  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
    required IconData icon,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: CupertinoColors.systemBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: CupertinoColors.systemGrey5,
          width: 0.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        child: Row(
          children: [
            Icon(
              icon,
              color: value
                  ? CupertinoColors.activeBlue
                  : CupertinoColors.systemGrey,
              size: 22,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: CupertinoColors.secondaryLabel,
                    ),
                  ),
                ],
              ),
            ),
            CupertinoSwitch(
              value: value,
              onChanged: onChanged,
              activeColor: CupertinoColors.activeBlue,
            ),
          ],
        ),
      ),
    );
  }

  // Primary button with iOS style
  Widget _buildPrimaryButton({
    required VoidCallback? onPressed,
    required String text,
    required bool isLoading,
  }) {
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton(
        onPressed: onPressed,
        color: CupertinoColors.activeBlue,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: isLoading
            ? const CupertinoActivityIndicator(color: CupertinoColors.white)
            : Text(
                text,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.5,
                ),
              ),
      ),
    );
  }

  // Delete button with iOS style
  Widget _buildDeleteButton() {
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton(
        onPressed: _isDeleting ? null : _deleteCommunity,
        color: CupertinoColors.systemBackground,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: _isDeleting
            ? const CupertinoActivityIndicator(
                color: CupertinoColors.destructiveRed)
            : Text(
                'Delete Community',
                style: const TextStyle(
                  color: CupertinoColors.destructiveRed,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.5,
                ),
              ),
      ),
    );
  }

  // Organizer info section with iOS style
  Widget _buildOrganizerInfoSection() {
    return FutureBuilder<String?>(
      future: _communityService.getUserRoleInCommunity(
        widget.community!['id'],
      ),
      builder: (context, snapshot) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CupertinoColors.systemGrey6,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: CupertinoColors.systemGrey5,
              width: 0.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Organizer Information',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Center(child: CupertinoActivityIndicator())
              else if (snapshot.hasError)
                Text(
                  'Error: ${snapshot.error}',
                  style: const TextStyle(color: CupertinoColors.systemRed),
                )
              else
                Text(
                  'Your role: ${snapshot.data ?? "Member"}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: CupertinoColors.secondaryLabel,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
