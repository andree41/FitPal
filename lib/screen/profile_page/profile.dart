// lib/screen/profile.dart
import 'package:flutter/material.dart';
import 'package:sport_community_finder/screen/profile_page/edit_profile.dart';
import 'package:sport_community_finder/screen/profile_page/settings.dart';
import 'package:sport_community_finder/screen/profile_page/widgets/sport_interest.dart';
import 'package:sport_community_finder/services/community_service.dart';
import 'package:sport_community_finder/services/past_events_service.dart';
import 'package:sport_community_finder/services/profile_service.dart';
import 'package:sport_community_finder/services/reviews_service.dart';
import 'package:sport_community_finder/services/sports_interests_service.dart';
import 'package:sport_community_finder/services/supabase_client.dart'
    as CustomSupabaseClient;
import 'package:sport_community_finder/screen/profile_page/followers_list_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sport_community_finder/screen/auth_page/login.dart';
import 'package:intl/intl.dart';
import 'package:sport_community_finder/screen/profile_page/widgets/profile_header_widget.dart';
import 'package:sport_community_finder/screen/profile_page/widgets/profile_tab_content_widget.dart';
import 'package:sport_community_finder/screen/profile_page/widgets/posts_tab_widget.dart';
import 'package:sport_community_finder/screen/profile_page/widgets/ratings_tab_widget.dart';
import 'package:sport_community_finder/screen/profile_page/widgets/sliver_app_bar_delegate.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final communityService = CommunityService();
  final profileService = ProfileService();
  final reviewsService = ReviewsService();
  final pastEventsService = PastEventsService();
  final sportsInterestsService = SportsInterestsService();
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _myCommunities = [];
  final ThemeMode _currentThemeMode = ThemeMode.light;
  bool _isLoading = true;

  Map<String, dynamic> _userData = {};

  List<Map<String, dynamic>> _reviews = [];
  List<Map<String, dynamic>> _pastEvents = [];
  List<Map<String, dynamic>> _userSports = [];
  int _followerCount = 0;
  int _eventCount = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadUserData();
    _loadJoinedCommunities();
    _loadReviews();
    _loadPastEvents();
    _loadSportsInterests();
    _loadFollowersCount();
    _loadEventCount();
  }

  Future<void> _loadSportsInterests() async {
    try {
      final sportsInterests =
          await sportsInterestsService.getUserSportsInterests();

      if (sportsInterests.isEmpty) {
        await _initializeDefaultSports();
        final updatedSportsInterests =
            await sportsInterestsService.getUserSportsInterests();
        _transformAndSetSportsInterests(updatedSportsInterests);
      } else {
        _transformAndSetSportsInterests(sportsInterests);
      }
    } catch (e) {
      debugPrint('Error loading sports interests: $e');
      setState(() {
        _userSports = [];
      });
    }
  }

  void _transformAndSetSportsInterests(
      List<Map<String, dynamic>> sportsInterests) {
    final List<Map<String, dynamic>> formattedSports =
        sportsInterests.map((sport) {
      IconData iconData = _getIconData(sport['icon_name']);

      return {
        'id': sport['id'],
        'name': sport['sport_name'],
        'icon': iconData,
        'selected': sport['is_selected'],
        'skill': sport['skill_level'],
        'representation': sport['representation'],
        'description': sport['description'] ?? '',
      };
    }).toList();

    setState(() {
      _userSports = formattedSports;
    });
  }

  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'sports_basketball':
        return Icons.sports_basketball;
      case 'directions_run':
        return Icons.directions_run;
      case 'sports_tennis':
        return Icons.sports_tennis;
      case 'sports_soccer':
        return Icons.sports_soccer;
      case 'sports_volleyball':
        return Icons.sports_volleyball;
      case 'pool':
        return Icons.pool;
      case 'directions_bike':
        return Icons.directions_bike;
      case 'golf_course':
        return Icons.golf_course;
      case 'sports_baseball':
        return Icons.sports_baseball;
      default:
        return Icons.sports;
    }
  }

  Future<void> _initializeDefaultSports() async {
    final defaultSports = [
      {
        'sport_name': 'Basketball',
        'icon_name': 'sports_basketball',
        'is_selected': true,
        'skill_level': 'Advanced',
        'representation': 'School',
        'description': ''
      },
      {
        'sport_name': 'Running',
        'icon_name': 'directions_run',
        'is_selected': true,
        'skill_level': 'Intermediate',
        'representation': 'Region',
        'description': ''
      },
      {
        'sport_name': 'Tennis',
        'icon_name': 'sports_tennis',
        'is_selected': true,
        'skill_level': 'Amateur',
        'representation': 'No',
        'description': ''
      },
      {
        'sport_name': 'Soccer',
        'icon_name': 'sports_soccer',
        'is_selected': false,
        'skill_level': 'Beginner',
        'representation': 'No',
        'description': ''
      },
      {
        'sport_name': 'Volleyball',
        'icon_name': 'sports_volleyball',
        'is_selected': false,
        'skill_level': 'Beginner',
        'representation': 'No',
        'description': ''
      }
    ];

    for (var sport in defaultSports) {
      try {
        await sportsInterestsService.addSportInterest(sport);
      } catch (e) {
        debugPrint('Error adding default sport ${sport['sport_name']}: $e');
      }
    }
  }

  Future<void> _loadPastEvents() async {
    try {
      final pastEvents = await pastEventsService.getUserPastEvents();
      setState(() {
        _pastEvents = pastEvents;
      });
    } catch (e) {
      debugPrint('Error loading past events: $e');
    }
  }

  Future<void> _loadReviews() async {
    try {
      final reviews = await reviewsService.getUserReviews();
      setState(() {
        _reviews = reviews.map((review) {
          final createdAt = DateTime.parse(review['created_at']);
          final formattedDate = DateFormat('MMMM d, yyyy').format(createdAt);

          return {
            'id': review['id'],
            'reviewer': review['reviewer_name'] ?? 'Unknown',
            'reviewerImage':
                review['reviewer_image'] ?? 'https://i.pravatar.cc/150?img=32',
            'event': review['event_name'] ??
                review['events']?['name'] ??
                'Unknown Event',
            'date': formattedDate,
            'rating': review['rating'],
            'text': review['review_text'],
            'eventId': review['event_id']
          };
        }).toList();
      });
    } catch (e) {
      debugPrint('Error loading reviews: $e');
    }
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);

    try {
      final data = await profileService.getUserProfile();

      String memberSince = 'New Member';
      if (data['created_at'] != null) {
        final createdAt = DateTime.parse(data['created_at']);
        final formatter = DateFormat('MMMM yyyy');
        memberSince = formatter.format(createdAt);
      }

      setState(() {
        _userData = {
          'name': data['full_name'] ?? 'New User',
          'role': data['role'] ?? 'Sports Enthusiast',
          'image': data['avatar_url'] ?? 'https://i.pravatar.cc/150?img=32',
          'email':
              data['email'] ?? supabase.auth.currentUser?.email ?? 'No email',
          'phone': data['phone'] ?? 'No phone',
          'location': data['location'] ?? 'No location',
          'bio': data['bio'] ?? 'No bio available',
          'memberSince': memberSince,
        };
      });
    } catch (e) {
      debugPrint('Error loading user data: $e');
      setState(() {
        _userData = {
          'name': 'Alex Johnson',
          'role': 'Sports Enthusiast',
          'image': 'https://i.pravatar.cc/150?img=32',
          'email': 'alex.johnson@example.com',
          'phone': '+1 (555) 123-4567',
          'location': 'San Francisco, CA',
          'bio': 'Sports enthusiast who loves basketball, running, and tennis.',
          'memberSince': 'January 2022',
        };
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadJoinedCommunities() async {
    setState(() => _isLoading = true);
    try {
      final communities = await communityService.getJoinedCommunities();
      setState(() {
        _myCommunities = communities;
      });
    } catch (e) {
      debugPrint('Error loading joined communities: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadFollowersCount() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId != null) {
        final count =
            await CustomSupabaseClient.SupabaseClient.getFollowersCount(userId);
        setState(() {
          _followerCount = count;
        });
      }
    } catch (e) {
      debugPrint('Error loading followers count: $e');
    }
  }

  Future<void> _loadEventCount() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        // Only get past events count
        final pastEvents = await pastEventsService.getUserPastEvents();

        setState(() {
          _eventCount = pastEvents.length;
        });
      }
    } catch (e) {
      debugPrint('Error loading past event count: $e');
    }
  }

  void _navigateToFollowersList() {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => FollowersListScreen(userId: userId),
        ),
      ).then((_) {
        _loadFollowersCount();
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SettingsScreen(
                    onLogout: () => _handleLogout(context),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: DefaultTabController(
        length: 3,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : NestedScrollView(
                headerSliverBuilder:
                    (BuildContext context, bool innerBoxIsScrolled) {
                  return <Widget>[
                    SliverToBoxAdapter(
                      child: ProfileHeaderWidget(
                        userData: _userData,
                        communityCount: _myCommunities.length,
                        followersCount: _followerCount,
                        eventCount: _eventCount,
                        onFollowersPressed: _navigateToFollowersList,
                      ),
                    ),
                    SliverPersistentHeader(
                      delegate: SliverAppBarDelegate(
                        TabBar(
                          controller: _tabController,
                          labelColor: Theme.of(context).colorScheme.primary,
                          unselectedLabelColor: Colors.grey,
                          indicatorColor: Theme.of(context).colorScheme.primary,
                          tabs: const [
                            Tab(text: 'Profile'),
                            Tab(text: 'Posts'),
                            Tab(text: 'Ratings'),
                          ],
                        ),
                      ),
                      pinned: true,
                    ),
                  ];
                },
                body: TabBarView(
                  controller: _tabController,
                  children: [
                    ProfileTabContentWidget(
                      userData: _userData,
                      userSports: _userSports,
                      myCommunities: _myCommunities,
                      pastEvents: _pastEvents,
                      onSportEdit: (sport) {
                        editSportInterest(context, _userSports, sport,
                            (updatedSports) {
                          setState(() {
                            _userSports = updatedSports;
                          });
                        });
                      },
                      onSportsUpdated: (updatedSports) async {
                        debugPrint(
                            'onSportsUpdated called, sports count: ${updatedSports.length}');

                        try {
                          if (updatedSports.isEmpty) {
                            debugPrint('Refreshing sports from database');
                            await _loadSportsInterests();
                            return;
                          }

                          setState(() {
                            for (int i = 0;
                                i < _userSports.length &&
                                    i < updatedSports.length;
                                i++) {
                              _userSports[i]['selected'] =
                                  updatedSports[i]['selected'];
                            }
                          });

                          for (int i = 0;
                              i < _userSports.length &&
                                  i < updatedSports.length;
                              i++) {
                            if (_userSports[i]['id'] != null) {
                              await sportsInterestsService.updateSportInterest(
                                _userSports[i]['id'],
                                {
                                  'is_selected': _userSports[i]['selected'],
                                  'skill_level': _userSports[i]['skill'],
                                  'representation': _userSports[i]
                                      ['representation'],
                                  'description':
                                      _userSports[i]['description'] ?? '',
                                },
                              );
                            }
                          }
                        } catch (e) {
                          debugPrint('Error updating sports interests: $e');
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(
                                    'Error updating sports interests: $e')),
                          );
                        }
                      },
                      loadJoinedCommunities: _loadJoinedCommunities,
                      navigateToEditProfile: _navigateToEditProfile,
                    ),
                    PostsTabWidget(userData: _userData),
                    RatingsTabWidget(reviews: _reviews),
                  ],
                ),
              ),
      ),
    );
  }

  void _handleLogout(BuildContext context) {
    final supabase = Supabase.instance.client;
    supabase.auth.signOut().then((_) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }).catchError((error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error logging out: $error')),
      );
    });
  }

  void _navigateToEditProfile(Map<String, dynamic> userData) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(userData: userData),
      ),
    );

    if (result != null && result is Map<String, dynamic>) {
      try {
        setState(() => _isLoading = true);

        final updatedUserData = Map<String, dynamic>.from(_userData);

        if (result['name'] != null) updatedUserData['name'] = result['name'];
        if (result['bio'] != null) updatedUserData['bio'] = result['bio'];
        if (result['role'] != null) updatedUserData['role'] = result['role'];
        if (result['image'] != null) updatedUserData['image'] = result['image'];
        if (result['email'] != null) updatedUserData['email'] = result['email'];
        if (result['phone'] != null) updatedUserData['phone'] = result['phone'];
        if (result['location'] != null) {
          updatedUserData['location'] = result['location'];
        }

        await profileService.updateProfile(result);

        await _loadUserData();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully')),
        );
      } catch (error) {
        debugPrint('Error updating profile: $error');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update profile: $error')),
        );
      } finally {
        setState(() => _isLoading = false);
        _loadJoinedCommunities();
      }
    }
  }
}
