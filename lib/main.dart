import 'package:flutter/material.dart';
import 'package:theme_provider/theme_provider.dart';
import 'package:sport_community_finder/screen/social_feed_page/social_feed.dart';
import 'package:sport_community_finder/screen/home_page/home.dart';
import 'package:sport_community_finder/screen/explore_page/explore.dart';
import 'package:sport_community_finder/screen/profile_page/profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sport_community_finder/screen/auth_page/login.dart';
import 'package:sport_community_finder/services/notification_service.dart';
import 'package:sport_community_finder/services/navigation_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize notification service first
  await NotificationService().init();

  await Supabase.initialize(
    url: 'https://ksfzbqmbipuudtanhhun.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImtzZnpicW1iaXB1dWR0YW5oaHVuIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NDIyMDAwNTUsImV4cCI6MjA1Nzc3NjA1NX0.2j5FESEadpzsflDxvNdQORUp8I6mwUMpltpEk0qqVq4',
  );

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ThemeProvider(
      saveThemesOnChange: true,
      loadThemeOnInit: true,
      themes: [
        AppTheme(
          id: "light_theme",
          description: "Light Theme",
          data: ThemeData(
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blue,
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          ),
        ),
        AppTheme(
          id: "dark_theme",
          description: "Dark Theme",
          data: ThemeData(
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blue,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
        ),
      ],
      child: ThemeConsumer(
        child: Builder(
          builder: (themeContext) => MaterialApp(
            title: 'Sport Community Finder',
            navigatorKey: NavigationService.navigatorKey, // Add this line
            theme: ThemeProvider.themeOf(themeContext).data,
            home: AuthWrapper(),
          ),
        ),
      ),
    );
  }
}

// New Auth Wrapper to check authentication status
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final _supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    // Listen for auth changes
    _supabase.auth.onAuthStateChange.listen((data) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return _supabase.auth.currentUser != null
        ? const MainScreen()
        : const LoginScreen();
  }
}

class MainScreen extends StatefulWidget {
  final int initialIndex;
  const MainScreen({super.key, this.initialIndex = 0});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  static final List<Widget> _screens = [
    const HomeScreen(),
    const ExploreScreen(),
    const SocialFeedScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
          child: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: (index) {
              setState(() {
                _selectedIndex = index;
              });
            },
            type: BottomNavigationBarType.fixed,
            elevation: 0,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.explore),
                label: 'Explore',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.groups),
                label: 'Social Feed',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
