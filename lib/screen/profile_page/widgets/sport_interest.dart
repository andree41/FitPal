import 'package:flutter/material.dart';
import 'package:sport_community_finder/services/sports_interests_service.dart';

final sportsInterestsService = SportsInterestsService();

// Add the SportInterestCard widget
class SportInterestCard extends StatelessWidget {
  final Map<String, dynamic> sport;
  final Function(Map<String, dynamic>) onEdit;

  const SportInterestCard({
    super.key,
    required this.sport,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      sport['icon'],
                      size: 24,
                      color: Theme.of(context).primaryColor,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      sport['name'],
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.edit, size: 18),
                  onPressed: () => onEdit(sport),
                  tooltip: 'Edit ${sport['name']}',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildInfoChip(context, 'Skill: ${sport['skill']}'),
                const SizedBox(width: 8),
                _buildInfoChip(
                    context, 'Representation: ${sport['representation']}'),
              ],
            ),
            if (sport['description'] != null && sport['description'].isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  sport['description'],
                  style: TextStyle(color: Colors.grey[700], height: 1.4),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(BuildContext context, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Theme.of(context).primaryColor,
        ),
      ),
    );
  }
}

// Simplified version of showSportSelectionDialog with proper state management
void showSportSelectionDialog(
    BuildContext context,
    List<Map<String, dynamic>> sports,
    Function(List<Map<String, dynamic>>) onSportsUpdated) {
  // Create a copy of the sports list for editing
  final List<Map<String, dynamic>> updatedSports =
      List.from(sports.map((sport) => Map.from(sport)));

  // Variables for the new sport
  bool showAddSportForm = false;
  String newSportName = '';
  String newSportIcon = 'sports';
  String newSportSkill = 'Beginner';
  String newSportRepresentation = 'No';
  String newSportDescription = '';

  // List of available sport icons
  final sportIcons = [
    {
      'name': 'Basketball',
      'icon_name': 'sports_basketball',
      'icon': Icons.sports_basketball
    },
    {
      'name': 'Running',
      'icon_name': 'directions_run',
      'icon': Icons.directions_run
    },
    {
      'name': 'Tennis',
      'icon_name': 'sports_tennis',
      'icon': Icons.sports_tennis
    },
    {
      'name': 'Soccer',
      'icon_name': 'sports_soccer',
      'icon': Icons.sports_soccer
    },
    {
      'name': 'Volleyball',
      'icon_name': 'sports_volleyball',
      'icon': Icons.sports_volleyball
    },
    {'name': 'Swimming', 'icon_name': 'pool', 'icon': Icons.pool},
    {
      'name': 'Cycling',
      'icon_name': 'directions_bike',
      'icon': Icons.directions_bike
    },
    {'name': 'Golf', 'icon_name': 'golf_course', 'icon': Icons.golf_course},
    {
      'name': 'Baseball',
      'icon_name': 'sports_baseball',
      'icon': Icons.sports_baseball
    },
    {'name': 'Generic Sport', 'icon_name': 'sports', 'icon': Icons.sports},
  ];

  showDialog(
    context: context,
    barrierDismissible: false, // Force user to use buttons
    builder: (context) {
      return StatefulBuilder(builder: (context, setState) {
        return AlertDialog(
          title: Text(
              showAddSportForm ? 'Add New Sport' : 'Select Sports Interests'),
          content: SingleChildScrollView(
            child: showAddSportForm
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Sport name
                      const Text('Sport Name:',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      TextField(
                        decoration: const InputDecoration(
                          hintText: 'Enter sport name...',
                        ),
                        onChanged: (value) {
                          newSportName = value;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Sport icon
                      const Text('Icon:',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      DropdownButton<String>(
                        isExpanded: true,
                        value: newSportIcon,
                        onChanged: (String? value) {
                          if (value != null) {
                            setState(() {
                              newSportIcon = value;
                            });
                          }
                        },
                        items: sportIcons.map<DropdownMenuItem<String>>((icon) {
                          return DropdownMenuItem<String>(
                            value: icon['icon_name'] as String,
                            child: Row(
                              children: [
                                Icon(icon['icon'] as IconData),
                                const SizedBox(width: 8),
                                Text(icon['name'] as String),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      // Skill level
                      const Text('Skill Level:',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      DropdownButton<String>(
                        isExpanded: true,
                        value: newSportSkill,
                        onChanged: (String? value) {
                          if (value != null) {
                            setState(() {
                              newSportSkill = value;
                            });
                          }
                        },
                        items: [
                          'Beginner',
                          'Intermediate',
                          'Advanced',
                          'Amateur'
                        ].map<DropdownMenuItem<String>>((level) {
                          return DropdownMenuItem<String>(
                            value: level,
                            child: Text(level),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      // Representation
                      const Text('Representation:',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      DropdownButton<String>(
                        isExpanded: true,
                        value: newSportRepresentation,
                        onChanged: (String? value) {
                          if (value != null) {
                            setState(() {
                              newSportRepresentation = value;
                            });
                          }
                        },
                        items: ['No', 'School', 'Region', 'National']
                            .map<DropdownMenuItem<String>>((rep) {
                          return DropdownMenuItem<String>(
                            value: rep,
                            child: Text(rep),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      // Description
                      const Text('Description:',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      TextField(
                        decoration: const InputDecoration(
                          hintText: 'Add details about your experience...',
                        ),
                        maxLines: 3,
                        onChanged: (value) {
                          newSportDescription = value;
                        },
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Select your sports interests:'),
                      const SizedBox(height: 16),
                      ...updatedSports.map((sport) {
                        return CheckboxListTile(
                          title: Row(
                            children: [
                              Icon(sport['icon']),
                              const SizedBox(width: 8),
                              Text(sport['name']),
                            ],
                          ),
                          value: sport['selected'],
                          onChanged: (bool? value) {
                            setState(() {
                              sport['selected'] = value ?? false;
                            });
                          },
                        );
                      }).toList(),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text('Add New Sport'),
                        onPressed: () {
                          setState(() {
                            showAddSportForm = true;
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(40),
                        ),
                      ),
                    ],
                  ),
          ),
          actions: [
            TextButton(
              child: Text(showAddSportForm ? 'Back' : 'Cancel'),
              onPressed: () {
                if (showAddSportForm) {
                  setState(() {
                    showAddSportForm = false;
                  });
                } else {
                  Navigator.of(context).pop();
                }
              },
            ),
            TextButton(
              child: Text(showAddSportForm ? 'Add Sport' : 'Save'),
              onPressed: () async {
                if (showAddSportForm) {
                  // Validate input
                  if (newSportName.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Please enter a sport name')),
                    );
                    return;
                  }

                  // Check for duplicate sport name
                  final sportNameLower = newSportName.toLowerCase();
                  if (updatedSports
                      .any((s) => s['name'].toLowerCase() == sportNameLower)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content:
                              Text('This sport already exists in your list')),
                    );
                    return;
                  }

                  try {
                    // Add sport to database
                    await sportsInterestsService.addSportInterest({
                      'sport_name': newSportName,
                      'icon_name': newSportIcon,
                      'is_selected': true, // New sports are selected by default
                      'skill_level': newSportSkill,
                      'representation': newSportRepresentation,
                      'description': newSportDescription,
                    });

                    // Return empty list to trigger a full refresh
                    onSportsUpdated([]);

                    // Show success message and close dialog
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Sport added successfully')),
                      );
                      Navigator.of(context).pop();
                    }
                  } catch (e) {
                    debugPrint('Error adding sport: $e');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error adding sport: $e')),
                      );
                    }
                  }
                } else {
                  // Save changes to existing sports
                  try {
                    // Apply changes to database
                    for (var sport in updatedSports) {
                      if (sport['id'] != null) {
                        await sportsInterestsService.updateSportInterest(
                          sport['id'],
                          {
                            'is_selected': sport['selected'],
                            'skill_level': sport['skill'],
                            'representation': sport['representation'],
                            'description': sport['description'] ?? '',
                          },
                        );
                      }
                    }

                    // Notify parent
                    onSportsUpdated(updatedSports);

                    // Close dialog
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Sports updated successfully')),
                      );
                      Navigator.of(context).pop();
                    }
                  } catch (e) {
                    debugPrint('Error updating sports: $e');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error updating sports: $e')),
                      );
                    }
                  }
                }
              },
            ),
          ],
        );
      });
    },
  );
}

// New function to show only the add sport form (without selection dialog)
void showAddSportDialog(BuildContext context, List<Map<String, dynamic>> sports,
    Function(List<Map<String, dynamic>>) onSportsUpdated) {
  // Variables for the new sport
  String newSportName = '';
  String newSportIcon = 'sports';
  String newSportSkill = 'Beginner';
  String newSportRepresentation = 'No';
  String newSportDescription = '';

  // List of available sport icons
  final sportIcons = [
    {
      'name': 'Basketball',
      'icon_name': 'sports_basketball',
      'icon': Icons.sports_basketball
    },
    {
      'name': 'Running',
      'icon_name': 'directions_run',
      'icon': Icons.directions_run
    },
    {
      'name': 'Tennis',
      'icon_name': 'sports_tennis',
      'icon': Icons.sports_tennis
    },
    {
      'name': 'Soccer',
      'icon_name': 'sports_soccer',
      'icon': Icons.sports_soccer
    },
    {
      'name': 'Volleyball',
      'icon_name': 'sports_volleyball',
      'icon': Icons.sports_volleyball
    },
    {'name': 'Swimming', 'icon_name': 'pool', 'icon': Icons.pool},
    {
      'name': 'Cycling',
      'icon_name': 'directions_bike',
      'icon': Icons.directions_bike
    },
    {'name': 'Golf', 'icon_name': 'golf_course', 'icon': Icons.golf_course},
    {
      'name': 'Baseball',
      'icon_name': 'sports_baseball',
      'icon': Icons.sports_baseball
    },
    {'name': 'Generic Sport', 'icon_name': 'sports', 'icon': Icons.sports},
  ];

  showDialog(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Add New Sport Interest'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sport name
                  const Text('Sport Name:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Enter sport name...',
                    ),
                    onChanged: (value) {
                      newSportName = value;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Sport icon
                  const Text('Icon:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: newSportIcon,
                    onChanged: (String? value) {
                      if (value != null) {
                        setState(() {
                          newSportIcon = value;
                        });
                      }
                    },
                    items: sportIcons.map<DropdownMenuItem<String>>((icon) {
                      return DropdownMenuItem<String>(
                        value: icon['icon_name'] as String,
                        child: Row(
                          children: [
                            Icon(icon['icon'] as IconData),
                            const SizedBox(width: 8),
                            Text(icon['name'] as String),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Skill level
                  const Text('Skill Level:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: newSportSkill,
                    onChanged: (String? value) {
                      if (value != null) {
                        setState(() {
                          newSportSkill = value;
                        });
                      }
                    },
                    items: ['Beginner', 'Intermediate', 'Advanced', 'Amateur']
                        .map<DropdownMenuItem<String>>((level) {
                      return DropdownMenuItem<String>(
                        value: level,
                        child: Text(level),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Representation
                  const Text('Representation:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: newSportRepresentation,
                    onChanged: (String? value) {
                      if (value != null) {
                        setState(() {
                          newSportRepresentation = value;
                        });
                      }
                    },
                    items: ['No', 'School', 'Region', 'National']
                        .map<DropdownMenuItem<String>>((rep) {
                      return DropdownMenuItem<String>(
                        value: rep,
                        child: Text(rep),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Description
                  const Text('Description:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Add details about your experience...',
                    ),
                    maxLines: 3,
                    onChanged: (value) {
                      newSportDescription = value;
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                child: const Text('Cancel'),
                onPressed: () => Navigator.of(context).pop(),
              ),
              ElevatedButton(
                child: const Text('Add Sport'),
                onPressed: () async {
                  // Validate input
                  if (newSportName.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Please enter a sport name')),
                    );
                    return;
                  }

                  // Check for duplicate sport name
                  final sportNameLower = newSportName.toLowerCase();
                  if (sports
                      .any((s) => s['name'].toLowerCase() == sportNameLower)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content:
                              Text('This sport already exists in your list')),
                    );
                    return;
                  }

                  try {
                    // Add sport to database
                    await sportsInterestsService.addSportInterest({
                      'sport_name': newSportName,
                      'icon_name': newSportIcon,
                      'is_selected': true, // New sports are selected by default
                      'skill_level': newSportSkill,
                      'representation': newSportRepresentation,
                      'description': newSportDescription,
                    });

                    // Return empty list to trigger a full refresh
                    onSportsUpdated([]);

                    // Show success message and close dialog
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Sport added successfully')),
                      );
                      Navigator.of(context).pop();
                    }
                  } catch (e) {
                    debugPrint('Error adding sport: $e');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error adding sport: $e')),
                      );
                    }
                  }
                },
              ),
            ],
          );
        },
      );
    },
  );
}

// Helper function to build the add sport form
Widget _buildAddSportForm(
  BuildContext context,
  StateSetter setState,
  String sportName,
  String iconName,
  bool isSelected,
  String skillLevel,
  String representation,
  String description,
  Function(String) onNameChanged,
  Function(String) onIconChanged,
  Function(bool) onSelectedChanged,
  Function(String) onSkillChanged,
  Function(String) onRepresentationChanged,
  Function(String) onDescriptionChanged,
) {
  // List of available sport icons with their names
  final sportIcons = [
    {
      'name': 'Sports Basketball',
      'icon_name': 'sports_basketball',
      'icon': Icons.sports_basketball
    },
    {
      'name': 'Running',
      'icon_name': 'directions_run',
      'icon': Icons.directions_run
    },
    {
      'name': 'Tennis',
      'icon_name': 'sports_tennis',
      'icon': Icons.sports_tennis
    },
    {
      'name': 'Soccer',
      'icon_name': 'sports_soccer',
      'icon': Icons.sports_soccer
    },
    {
      'name': 'Volleyball',
      'icon_name': 'sports_volleyball',
      'icon': Icons.sports_volleyball
    },
    {'name': 'Swimming', 'icon_name': 'pool', 'icon': Icons.pool},
    {
      'name': 'Cycling',
      'icon_name': 'directions_bike',
      'icon': Icons.directions_bike
    },
    {'name': 'Golf', 'icon_name': 'golf_course', 'icon': Icons.golf_course},
    {
      'name': 'Baseball',
      'icon_name': 'sports_baseball',
      'icon': Icons.sports_baseball
    },
    {'name': 'Generic Sport', 'icon_name': 'sports', 'icon': Icons.sports},
  ];

  // Get the current icon data
  final currentIcon = sportIcons.firstWhere(
    (item) => item['icon_name'] == iconName,
    orElse: () => sportIcons.last,
  );

  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Sport Name:', style: TextStyle(fontWeight: FontWeight.bold)),
      TextField(
        decoration: const InputDecoration(
          hintText: 'Enter sport name...',
        ),
        controller: TextEditingController(text: sportName),
        onChanged: onNameChanged,
      ),
      const SizedBox(height: 16),
      const Text('Icon:', style: TextStyle(fontWeight: FontWeight.bold)),
      DropdownButton<String>(
        isExpanded: true,
        value: iconName,
        onChanged: (String? newValue) {
          if (newValue != null) {
            setState(() {
              onIconChanged(newValue);
            });
          }
        },
        items: sportIcons.map<DropdownMenuItem<String>>((item) {
          return DropdownMenuItem<String>(
            value: item['icon_name'] as String,
            child: Row(
              children: [
                Icon(item['icon'] as IconData),
                const SizedBox(width: 8),
                Text(item['name'] as String),
              ],
            ),
          );
        }).toList(),
      ),
      const SizedBox(height: 16),
      SwitchListTile(
        title: const Text('Selected'),
        subtitle: const Text('Include in your interests'),
        value: isSelected,
        onChanged: (bool value) {
          setState(() {
            onSelectedChanged(value);
          });
        },
      ),
      const SizedBox(height: 16),
      const Text('Skill Level:', style: TextStyle(fontWeight: FontWeight.bold)),
      DropdownButton<String>(
        isExpanded: true,
        value: skillLevel,
        onChanged: (String? newValue) {
          if (newValue != null) {
            setState(() {
              onSkillChanged(newValue);
            });
          }
        },
        items: ['Beginner', 'Intermediate', 'Advanced', 'Amateur']
            .map<DropdownMenuItem<String>>((value) {
          return DropdownMenuItem<String>(
            value: value,
            child: Text(value),
          );
        }).toList(),
      ),
      const SizedBox(height: 16),
      const Text('Representation:',
          style: TextStyle(fontWeight: FontWeight.bold)),
      DropdownButton<String>(
        isExpanded: true,
        value: representation,
        onChanged: (String? newValue) {
          if (newValue != null) {
            setState(() {
              onRepresentationChanged(newValue);
            });
          }
        },
        items: ['No', 'School', 'Region', 'National']
            .map<DropdownMenuItem<String>>((value) {
          return DropdownMenuItem<String>(
            value: value,
            child: Text(value),
          );
        }).toList(),
      ),
      const SizedBox(height: 16),
      const Text('Description:', style: TextStyle(fontWeight: FontWeight.bold)),
      TextField(
        decoration: const InputDecoration(
          hintText: 'Add more details about your experience...',
        ),
        maxLines: 3,
        controller: TextEditingController(text: description),
        onChanged: onDescriptionChanged,
      ),
    ],
  );
}

void editSportInterest(
    BuildContext context,
    List<Map<String, dynamic>> allSports,
    Map<String, dynamic> sport,
    Function(List<Map<String, dynamic>>) onSportsUpdated) {
  // Create copies for editing
  final List<Map<String, dynamic>> updatedSports = List.from(allSports);
  final Map<String, dynamic> editedSport = Map.from(sport);
  final int sportIndex =
      updatedSports.indexWhere((s) => s['name'] == sport['name']);

  // Default skill level and representation
  String skillLevel = sport['skill'] ?? 'Beginner';
  String representation = sport['representation'] ?? 'No';
  String description = sport['description'] ?? '';

  showDialog(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text('Edit ${sport['name']} Interest'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Skill level dropdown
                  const Text('Skill Level:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: skillLevel,
                    onChanged: (newValue) {
                      setState(() {
                        skillLevel = newValue!;
                      });
                    },
                    items: ['Beginner', 'Intermediate', 'Advanced', 'Amateur']
                        .map<DropdownMenuItem<String>>((value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Representation dropdown
                  const Text('Representation:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: representation,
                    onChanged: (newValue) {
                      setState(() {
                        representation = newValue!;
                      });
                    },
                    items: ['No', 'School', 'Region', 'National']
                        .map<DropdownMenuItem<String>>((value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Description text field
                  const Text('Description:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Add more details about your experience...',
                    ),
                    maxLines: 3,
                    controller: TextEditingController(text: description),
                    onChanged: (value) {
                      description = value;
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                child: const Text('Cancel'),
                onPressed: () => Navigator.of(context).pop(),
              ),
              TextButton(
                child: const Text('Save'),
                onPressed: () async {
                  // Update local copy with new values
                  editedSport['skill'] = skillLevel;
                  editedSport['representation'] = representation;
                  editedSport['description'] = description;

                  // Update the sport in the list
                  if (sportIndex != -1) {
                    updatedSports[sportIndex] = editedSport;
                  }

                  try {
                    // Save to database using the service
                    if (editedSport['id'] != null) {
                      await sportsInterestsService.updateSportInterest(
                        editedSport['id'],
                        {
                          'is_selected': editedSport['selected'],
                          'skill_level': skillLevel,
                          'representation': representation,
                          'description': description,
                        },
                      );
                    } else {
                      // If it's a new sport (no id), add it
                      await sportsInterestsService.addSportInterest({
                        'sport_name': editedSport['name'],
                        'icon_name': _getIconName(editedSport['icon']),
                        'is_selected': editedSport['selected'] ?? true,
                        'skill_level': skillLevel,
                        'representation': representation,
                        'description': description,
                      });
                    }

                    // Update UI
                    onSportsUpdated(updatedSports);

                    // Show success message
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text('${sport['name']} details updated')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error updating sport: $e')),
                      );
                    }
                  }

                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
            ],
          );
        },
      );
    },
  );
}

// Helper function to convert IconData to icon_name string
String _getIconName(IconData icon) {
  if (icon == Icons.sports_basketball) return 'sports_basketball';
  if (icon == Icons.directions_run) return 'directions_run';
  if (icon == Icons.sports_tennis) return 'sports_tennis';
  if (icon == Icons.sports_soccer) return 'sports_soccer';
  if (icon == Icons.sports_volleyball) return 'sports_volleyball';
  if (icon == Icons.pool) return 'pool';
  if (icon == Icons.directions_bike) return 'directions_bike';
  if (icon == Icons.golf_course) return 'golf_course';
  if (icon == Icons.sports_baseball) return 'sports_baseball';
  return 'sports'; // default
}
