import 'package:flutter/material.dart';

/// A service that provides navigation capabilities throughout the app
class NavigationService {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static NavigatorState? get navigator => navigatorKey.currentState;

  // Navigate to a named route
  static Future<dynamic> navigateTo(String routeName, {Object? arguments}) {
    return navigator!.pushNamed(routeName, arguments: arguments);
  }

  // Navigate with a route
  static Future<dynamic> navigateWithRoute(Route route) {
    return navigator!.push(route);
  }
}
