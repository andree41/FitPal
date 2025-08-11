import 'package:flutter/material.dart';
import 'package:sport_community_finder/screen/explore_page/explore.dart';

class CategorySelectionScreen extends StatefulWidget {
  const CategorySelectionScreen({super.key});

  @override
  State<CategorySelectionScreen> createState() =>
      _CategorySelectionScreenState();
}

class _CategorySelectionScreenState extends State<CategorySelectionScreen>
    with TickerProviderStateMixin {
  final Set<String> _selectedCategories = <String>{};

  // Add animation controller for smoother interactions
  late AnimationController _animationController;

  // Categories data
  final List<Map<String, dynamic>> _categories = [
    {
      'name': 'Basketball',
      'icon': Icons.sports_basketball,
      'color': Colors.orange,
      'image':
          'https://images.unsplash.com/photo-1546519638-68e109498ffc?q=80&w=2070',
    },
    {
      'name': 'Soccer',
      'icon': Icons.sports_soccer,
      'color': Colors.green,
      'image':
          'https://images.unsplash.com/photo-1579952363873-27f3bade9f55?q=80&w=2070',
    },
    {
      'name': 'Tennis',
      'icon': Icons.sports_tennis,
      'color': Colors.yellow.shade800,
      'image':
          'https://images.unsplash.com/photo-1595435934249-5df7ed86e1c0?q=80&w=2070',
    },
    {
      'name': 'Running',
      'icon': Icons.directions_run,
      'color': Colors.blue,
      'image':
          'https://images.unsplash.com/photo-1552674605-db6ffd4facb5?q=80&w=2070',
    },
    {
      'name': 'Cycling',
      'icon': Icons.directions_bike,
      'color': Colors.red,
      'image':
          'https://images.unsplash.com/photo-1517649763962-0c623066013b?q=80&w=2070',
    },
    {
      'name': 'Swimming',
      'icon': Icons.pool,
      'color': Colors.lightBlue,
      'image':
          'https://images.unsplash.com/photo-1576610616656-d3aa5d1f4534?q=80&w=2060',
    },
    {
      'name': 'Volleyball',
      'icon': Icons.sports_volleyball,
      'color': Colors.amber,
      'image':
          'https://images.unsplash.com/photo-1553005746-9c3119db7f47?q=80&w=2069',
    },
    {
      'name': 'Yoga',
      'icon': Icons.self_improvement,
      'color': Colors.purple,
      'image':
          'https://images.unsplash.com/photo-1599447421416-3414985e6928?q=80&w=2070',
    },
    {
      'name': 'Hiking',
      'icon': Icons.terrain,
      'color': Colors.brown,
      'image':
          'https://images.unsplash.com/photo-1551632811-561732d1e306?q=80&w=2070',
    },
    {
      'name': 'Golf',
      'icon': Icons.golf_course,
      'color': Colors.green.shade700,
      'image':
          'https://images.unsplash.com/photo-1535131749006-b7d58e7ffca0?q=80&w=2070',
    },
    {
      'name': 'Baseball',
      'icon': Icons.sports_baseball,
      'color': Colors.redAccent,
      'image':
          'https://images.unsplash.com/photo-1508345228704-935cc84bf5e2?q=80&w=2070',
    },
    {
      'name': 'Martial Arts',
      'icon': Icons.sports_kabaddi,
      'color': Colors.brown.shade700,
      'image':
          'https://images.unsplash.com/photo-1555597673-b21d5c3c8c9e?q=80&w=2071',
    },
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100], // Add a subtle background color
      appBar: AppBar(
        title: const Text('Choose Your Sports'),
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Enhanced header with better styling
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'What sports are you interested in?',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Select the categories to find communities and events that match your interests',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
              ],
            ),
          ),

          // Selection counter with pill-shaped indicator
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: _selectedCategories.isNotEmpty
                  ? Theme.of(context).colorScheme.primary.withAlpha(25)
                  : Colors.grey.withAlpha(25),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: _selectedCategories.isNotEmpty
                      ? Theme.of(context).colorScheme.primary
                      : Colors.grey,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  _selectedCategories.isEmpty
                      ? 'No categories selected'
                      : '${_selectedCategories.length} categories selected',
                  style: TextStyle(
                    color: _selectedCategories.isNotEmpty
                        ? Theme.of(context).colorScheme.primary
                        : Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Improved grid layout
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 1.0, // Perfect squares
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected =
                    _selectedCategories.contains(category['name']);

                return _buildEnhancedCategoryCard(
                  category: category,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedCategories.remove(category['name']);
                      } else {
                        _selectedCategories.add(category['name']);
                      }
                      // Trigger animation effect
                      _animationController.reset();
                      _animationController.forward();
                    });
                  },
                );
              },
            ),
          ),
        ],
      ),
      // Enhanced bottom navigation area
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.grey,
                spreadRadius: 1,
                blurRadius: 5,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton(
                onPressed:
                    _selectedCategories.isEmpty ? null : _continueToExplore,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  disabledBackgroundColor: Colors.grey[300],
                ),
                child: Text(
                  _selectedCategories.isEmpty
                      ? 'SELECT CATEGORIES TO CONTINUE'
                      : 'CONTINUE TO EXPLORE',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ExploreScreen(),
                    ),
                  );
                },
                style: TextButton.styleFrom(
                  foregroundColor: Colors.grey[600],
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text(
                  'Skip for now',
                  style: TextStyle(
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEnhancedCategoryCard({
    required Map<String, dynamic> category,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        // Apply a scale effect when selected
        final scale =
            isSelected ? 1.0 + (_animationController.value * 0.05) : 1.0;

        return Transform.scale(
          scale: scale,
          child: GestureDetector(
            onTap: onTap,
            child: Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: isSelected
                    ? BorderSide(
                        color: Theme.of(context).colorScheme.primary,
                        width: 2.5,
                      )
                    : BorderSide.none,
              ),
              elevation: isSelected ? 4 : 1,
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  // Image background
                  Container(
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: NetworkImage(category['image']),
                        fit: BoxFit.cover,
                        colorFilter: ColorFilter.mode(
                          Colors.black.withOpacity(0.35),
                          BlendMode.darken,
                        ),
                      ),
                    ),
                  ),

                  // Gradient overlay for better text readability
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.6),
                        ],
                        stops: const [0.6, 1.0],
                      ),
                    ),
                  ),

                  // Content
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Selection indicator
                        if (isSelected)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 12,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Selected',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        const Spacer(),

                        // Icon
                        Icon(
                          category['icon'],
                          color: Colors.white,
                          size: 32,
                        ),

                        const SizedBox(height: 8),

                        // Category name
                        Text(
                          category['name'],
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            shadows: [
                              Shadow(
                                offset: Offset(0, 1),
                                blurRadius: 3.0,
                                color: Color.fromARGB(150, 0, 0, 0),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _continueToExplore() {
    // Navigate to Explore screen with selected categories
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ExploreScreen(
          initialFilter:
              _selectedCategories.first, // Pass the first selected category
          selectedCategories:
              _selectedCategories.toList(), // Pass all selected categories
        ),
      ),
    );
  }
}
