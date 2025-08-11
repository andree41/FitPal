// lib/utilities/data_seeder.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DataSeederScreen extends StatefulWidget {
  const DataSeederScreen({super.key});

  @override
  State<DataSeederScreen> createState() => _DataSeederScreenState();
}

class _DataSeederScreenState extends State<DataSeederScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  bool _isLoading = false;
  String _message = '';
  final List<String> _logMessages = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Database Management'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            const Center(
              child: Text(
                'Supabase Database Seeder',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 8),

            const Center(
              child: Text(
                'This utility helps populate your database with sample data',
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 32),

            // Status message
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_message.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _message.contains('Error')
                      ? Colors.red.shade50
                      : Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _message.contains('Error')
                        ? Colors.red.shade300
                        : Colors.green.shade300,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _message.contains('Error')
                          ? Icons.error_outline
                          : Icons.check_circle_outline,
                      color: _message.contains('Error')
                          ? Colors.red.shade700
                          : Colors.green.shade700,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _message,
                        style: TextStyle(
                          color: _message.contains('Error')
                              ? Colors.red.shade700
                              : Colors.green.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 32),

            // Data seeding options
            Text(
              'DATA TABLES',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 16),

            _buildTableCard(
              title: 'Communities',
              description:
                  'Sport communities with members, locations and activities',
              icon: Icons.groups,
              onSeed: _seedCommunities,
              color: Colors.blue,
            ),

            _buildTableCard(
              title: 'Events',
              description: 'Sport events with venues, times and participants',
              icon: Icons.event,
              onSeed: _seedEvents,
              color: Colors.orange,
            ),

            _buildTableCard(
              title: 'Users',
              description:
                  'User profiles with preferences and activity history',
              icon: Icons.person,
              onSeed: _seedUsers,
              color: Colors.green,
            ),

            _buildTableCard(
              title: 'All Data',
              description:
                  'Seed all tables at once with consistent relationships',
              icon: Icons.all_inclusive,
              onSeed: _seedAllData,
              color: Colors.purple,
            ),

            const SizedBox(height: 24),

            // Danger zone
            Text(
              'DANGER ZONE',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.red[700],
              ),
            ),

            const SizedBox(height: 16),

            _buildDangerCard(
              title: 'Clear All Data',
              description: 'Warning: This will delete all data from all tables',
              icon: Icons.delete_forever,
              onExecute: _clearAllTables,
            ),

            const SizedBox(height: 24),

            // Logs section
            if (_logMessages.isNotEmpty) ...[
              Text(
                'OPERATION LOG',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 200,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: ListView.builder(
                  itemCount: _logMessages.length,
                  itemBuilder: (context, index) {
                    final message = _logMessages[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${index + 1}. ',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              message,
                              style: TextStyle(
                                color: message.contains('Error')
                                    ? Colors.red[700]
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTableCard({
    required String title,
    required String description,
    required IconData icon,
    required Function() onSeed,
    required Color color,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: _isLoading ? null : onSeed,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDangerCard({
    required String title,
    required String description,
    required IconData icon,
    required Function() onExecute,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.red[200]!),
      ),
      child: InkWell(
        onTap: _isLoading ? null : () => _showConfirmationDialog(onExecute),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: Colors.red[700],
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.red[700],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        color: Colors.red[300],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  void _showConfirmationDialog(Function() onConfirm) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Action'),
        content: const Text(
          'This action cannot be undone. Are you sure you want to proceed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            child: const Text('PROCEED'),
          ),
        ],
      ),
    );
  }

  Future<void> _seedCommunities() async {
    setState(() {
      _isLoading = true;
      _message = 'Seeding communities table...';
    });

    try {
      _addLogMessage('Starting to seed communities...');

      // First check if table exists, if not create it
      final response = await _supabase
          .rpc('table_exists', params: {'tablename': 'communities'});
      if (response != true) {
        _addLogMessage('Communities table not found. Creating...');
        await _supabase.rpc('execute_sql', params: {
          'sql': '''
          CREATE TABLE communities (
            id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
            name TEXT NOT NULL,
            description TEXT,
            category TEXT NOT NULL,
            location TEXT NOT NULL,
            members INTEGER DEFAULT 0,
            rating FLOAT DEFAULT 0,
            image TEXT,
            latitude FLOAT,
            longitude FLOAT,
            created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
          )
          '''
        });
        _addLogMessage('Communities table created successfully.');
      }

      // Clear existing data
      await _supabase.from('communities').delete().neq('id', '0');
      _addLogMessage('Cleared existing communities data.');

      // Insert sample communities
      await _supabase.from('communities').insert([
        {
          'name': 'Downtown Basketball Club',
          'description':
              'A club for basketball enthusiasts of all skill levels. We play pickup games every weekend and organize tournaments every month.',
          'category': 'Basketball',
          'location': 'Central Park Courts',
          'members': 128,
          'rating': 4.7,
          'image':
              'https://images.unsplash.com/photo-1546519638-68e109498ffc?q=80&w=2070',
          'latitude': 40.785091,
          'longitude': -73.968285,
        },
        {
          'name': 'Morning Runners',
          'description':
              'Join us for morning runs through the park! All paces welcome, from beginners to marathon runners.',
          'category': 'Running',
          'location': 'Riverside Park',
          'members': 94,
          'rating': 4.5,
          'image':
              'https://images.unsplash.com/photo-1552674605-db6ffd4facb5?q=80&w=2070',
          'latitude': 40.801958,
          'longitude': -73.972078,
        },
        {
          'name': 'Weekend Soccer League',
          'description':
              'Casual weekend soccer games for adults. We have teams of varying skill levels and play every Saturday.',
          'category': 'Soccer',
          'location': 'Memorial Field',
          'members': 156,
          'rating': 4.2,
          'image':
              'https://images.unsplash.com/photo-1579952363873-27f3bade9f55?q=80&w=2070',
          'latitude': 40.774387,
          'longitude': -73.897807,
        },
        {
          'name': 'City Tennis Association',
          'description':
              'Join our tennis community for matches, lessons, and tournaments. All skill levels are welcome!',
          'category': 'Tennis',
          'location': 'Lincoln Park Tennis Courts',
          'members': 84,
          'rating': 4.6,
          'image':
              'https://images.unsplash.com/photo-1595435934249-5df7ed86e1c0?q=80&w=2070',
          'latitude': 40.778434,
          'longitude': -73.982634,
        },
        {
          'name': 'Yoga in the Park',
          'description':
              'Morning yoga sessions in various parks around the city. Connect with nature and improve your health.',
          'category': 'Yoga',
          'location': 'Multiple Locations',
          'members': 63,
          'rating': 4.9,
          'image':
              'https://images.unsplash.com/photo-1599447421416-3414985e6928?q=80&w=2070',
          'latitude': 40.791963,
          'longitude': -73.952323,
        },
      ]);

      _addLogMessage('Added 5 sample communities successfully');
      setState(() {
        _message = 'Communities table seeded successfully!';
      });
    } catch (e) {
      _addLogMessage('Error seeding communities: $e');
      setState(() {
        _message = 'Error seeding communities: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _seedEvents() async {
    setState(() {
      _isLoading = true;
      _message = 'Seeding events table...';
    });

    try {
      _addLogMessage('Starting to seed events...');

      // First check if table exists, if not create it
      final response =
          await _supabase.rpc('table_exists', params: {'tablename': 'events'});
      if (response != true) {
        _addLogMessage('Events table not found. Creating...');
        await _supabase.rpc('execute_sql', params: {
          'sql': '''
          CREATE TABLE events (
            id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
            name TEXT NOT NULL,
            description TEXT,
            category TEXT NOT NULL,
            location TEXT NOT NULL,
            date TIMESTAMP WITH TIME ZONE,
            time TEXT,
            attendees INTEGER DEFAULT 0,
            capacity INTEGER NOT NULL,
            image TEXT,
            price FLOAT DEFAULT 0,
            is_free BOOLEAN DEFAULT true,
            latitude FLOAT,
            longitude FLOAT,
            community_id UUID,
            skill_level TEXT,
            game_format TEXT,
            activity_type TEXT,
            created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
          )
          '''
        });
        _addLogMessage('Events table created successfully.');
      }

      // Clear existing data
      await _supabase.from('events').delete().neq('id', '0');
      _addLogMessage('Cleared existing events data.');

      // Insert sample events
      await _supabase.from('events').insert([
        {
          'name': 'Weekend Basketball Tournament',
          'description':
              'Join our 3-on-3 tournament this weekend. Teams will be formed on site. Cash prize for winners!',
          'category': 'Basketball',
          'location': 'Central Park Courts',
          'date': '2023-11-25T10:00:00',
          'time': '10:00 AM',
          'attendees': 24,
          'capacity': 32,
          'image':
              'https://images.unsplash.com/photo-1546519638-68e109498ffc?q=80&w=2070',
          'price': 15,
          'is_free': false,
          'latitude': 40.785091,
          'longitude': -73.968285,
          'skill_level': 'All Levels',
          'game_format': 'Tournament',
          'activity_type': 'Competitive',
        },
        {
          'name': 'Morning Yoga in the Park',
          'description':
              'Start your day with a relaxing yoga session in the park. Bring your own mat. Suitable for all levels.',
          'category': 'Yoga',
          'location': 'Meadow Gardens',
          'date': '2023-11-26T08:00:00',
          'time': '8:00 AM',
          'attendees': 18,
          'capacity': 30,
          'image':
              'https://images.unsplash.com/photo-1599447421416-3414985e6928?q=80&w=2070',
          'price': 0,
          'is_free': true,
          'latitude': 40.791963,
          'longitude': -73.952323,
          'skill_level': 'Beginner',
          'game_format': 'Casual',
          'activity_type': 'Regular',
        },
        {
          'name': 'Weekly Soccer Pickup Game',
          'description':
              'Join our casual 5v5 soccer games every Tuesday evening. Teams are formed on-site with a focus on balanced play.',
          'category': 'Soccer',
          'location': 'Memorial Field',
          'date': '2023-11-28T18:30:00',
          'time': '6:30 PM',
          'attendees': 16,
          'capacity': 22,
          'image':
              'https://images.unsplash.com/photo-1579952363873-27f3bade9f55?q=80&w=2070',
          'price': 5,
          'is_free': false,
          'latitude': 40.774387,
          'longitude': -73.897807,
          'skill_level': 'Intermediate',
          'game_format': 'Casual',
          'activity_type': 'Regular',
        },
        {
          'name': 'Tennis Singles Tournament',
          'description':
              'Annual singles tournament open to players of all levels. Prizes for winners and runners-up in each division.',
          'category': 'Tennis',
          'location': 'Westside Tennis Club',
          'date': '2023-12-02T09:00:00',
          'time': '9:00 AM',
          'attendees': 12,
          'capacity': 16,
          'image':
              'https://images.unsplash.com/photo-1595435934249-5df7ed86e1c0?q=80&w=2070',
          'price': 25,
          'is_free': false,
          'latitude': 40.778434,
          'longitude': -73.982634,
          'skill_level': 'Advanced',
          'game_format': 'Tournament',
          'activity_type': 'Competitive',
        },
        {
          'name': 'Community 5K Run',
          'description':
              'Join our monthly community 5K run! Runners of all speeds welcome. Track your time and improve each month.',
          'category': 'Running',
          'location': 'Riverside Park Trail',
          'date': '2023-12-03T07:30:00',
          'time': '7:30 AM',
          'attendees': 45,
          'capacity': 100,
          'image':
              'https://images.unsplash.com/photo-1552674605-db6ffd4facb5?q=80&w=2070',
          'price': 10,
          'is_free': false,
          'latitude': 40.801958,
          'longitude': -73.972078,
          'skill_level': 'All Levels',
          'game_format': 'Race',
          'activity_type': 'Regular',
        },
      ]);

      _addLogMessage('Added 5 sample events successfully');
      setState(() {
        _message = 'Events table seeded successfully!';
      });
    } catch (e) {
      _addLogMessage('Error seeding events: $e');
      setState(() {
        _message = 'Error seeding events: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _seedUsers() async {
    setState(() {
      _isLoading = true;
      _message = 'Seeding users table...';
    });

    try {
      _addLogMessage('Starting to seed user profiles...');

      // First check if table exists, if not create it
      final response = await _supabase
          .rpc('table_exists', params: {'tablename': 'user_profiles'});
      if (response != true) {
        _addLogMessage('User profiles table not found. Creating...');
        await _supabase.rpc('execute_sql', params: {
          'sql': '''
          CREATE TABLE user_profiles (
            id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
            username TEXT UNIQUE NOT NULL,
            full_name TEXT NOT NULL,
            email TEXT UNIQUE,
            avatar_url TEXT,
            bio TEXT,
            location TEXT,
            favorite_sports TEXT[],
            rating FLOAT DEFAULT 5.0,
            joined_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
          )
          '''
        });
        _addLogMessage('User profiles table created successfully.');
      }

      // Clear existing data
      await _supabase.from('user_profiles').delete().neq('id', '0');
      _addLogMessage('Cleared existing user profiles data.');

      // Insert sample user profiles
      await _supabase.from('user_profiles').insert([
        {
          'username': 'michael23',
          'full_name': 'Michael Johnson',
          'email': 'michael@example.com',
          'avatar_url': 'https://randomuser.me/api/portraits/men/32.jpg',
          'bio':
              'Basketball enthusiast looking for pickup games. I\'ve been playing for 10 years and love meeting new players.',
          'location': 'New York, NY',
          'favorite_sports': ['Basketball', 'Tennis'],
          'rating': 4.8,
        },
        {
          'username': 'sarahw',
          'full_name': 'Sarah Wilson',
          'email': 'sarah@example.com',
          'avatar_url': 'https://randomuser.me/api/portraits/women/44.jpg',
          'bio':
              'Marathon runner and yoga instructor. Always looking for running partners or people to practice yoga with.',
          'location': 'Brooklyn, NY',
          'favorite_sports': ['Running', 'Yoga'],
          'rating': 4.9,
        },
        {
          'username': 'davidb',
          'full_name': 'David Brown',
          'email': 'david@example.com',
          'avatar_url': 'https://randomuser.me/api/portraits/men/22.jpg',
          'bio':
              'Soccer player since childhood. I organize weekly games and always welcome new players of any skill level.',
          'location': 'Queens, NY',
          'favorite_sports': ['Soccer', 'Running'],
          'rating': 4.6,
        },
        {
          'username': 'emma28',
          'full_name': 'Emma Taylor',
          'email': 'emma@example.com',
          'avatar_url': 'https://randomuser.me/api/portraits/women/28.jpg',
          'bio':
              'Tennis enthusiast and former college player. Looking for doubles partners or practice sessions.',
          'location': 'New York, NY',
          'favorite_sports': ['Tennis', 'Swimming'],
          'rating': 4.7,
        },
        {
          'username': 'james_r',
          'full_name': 'James Rodriguez',
          'email': 'james@example.com',
          'avatar_url': 'https://randomuser.me/api/portraits/men/45.jpg',
          'bio':
              'Yoga instructor specializing in vinyasa flow. I host weekly community sessions in various parks.',
          'location': 'Manhattan, NY',
          'favorite_sports': ['Yoga', 'Swimming', 'Hiking'],
          'rating': 5.0,
        },
      ]);

      _addLogMessage('Added 5 sample user profiles successfully');
      setState(() {
        _message = 'User profiles table seeded successfully!';
      });
    } catch (e) {
      _addLogMessage('Error seeding user profiles: $e');
      setState(() {
        _message = 'Error seeding user profiles: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _seedAllData() async {
    setState(() {
      _isLoading = true;
      _message = 'Seeding all tables...';
    });

    try {
      await _seedUsers();
      await _seedCommunities();
      await _seedEvents();

      // Additional relationships could be seeded here

      setState(() {
        _message = 'All tables seeded successfully!';
      });
    } catch (e) {
      _addLogMessage('Error during complete data seeding: $e');
      setState(() {
        _message = 'Error seeding data: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _clearAllTables() async {
    setState(() {
      _isLoading = true;
      _message = 'Clearing all tables...';
    });

    try {
      _addLogMessage('Clearing all data from tables...');

      // Clear tables in reverse dependency order
      await _supabase.from('events').delete().neq('id', '0');
      _addLogMessage('Cleared events table');

      await _supabase.from('communities').delete().neq('id', '0');
      _addLogMessage('Cleared communities table');

      await _supabase.from('user_profiles').delete().neq('id', '0');
      _addLogMessage('Cleared user_profiles table');

      setState(() {
        _message = 'All tables cleared successfully!';
      });
    } catch (e) {
      _addLogMessage('Error clearing tables: $e');
      setState(() {
        _message = 'Error clearing tables: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _addLogMessage(String message) {
    setState(() {
      _logMessages.insert(
          0, '${DateTime.now().toString().substring(11, 19)} - $message');
    });
  }
}
