import 'package:flutter/material.dart';
import 'package:hr360/models/user.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/routes/route_guards.dart';
import 'package:hr360/routes/app_routes.dart';

class NavigationService {
  NavigationService._privateConstructor();
  static final NavigationService _instance = NavigationService._privateConstructor();
  static NavigationService get instance => _instance;

  NavigatorState? get navigator => navigatorKey.currentState;

  // Navigation history stack
  final List<String> _navigationHistory = [];

  List<String> get navigationHistory => List.unmodifiable(_navigationHistory);

  // Navigate to named route with guards
  Future<T?> navigateTo<T extends Object?>(
    String routeName, {
    Object? arguments,
    bool replace = false,
    bool clearStack = false,
  }) async {
    debugPrint('NavigationService: navigateTo called for $routeName');
    if (navigator == null) {
      debugPrint('NavigationService: CRITICAL - navigator is null! navigatorKey.currentState is null.');
      debugPrint('NavigationService: Check if MaterialApp is mounted and navigatorKey is passed to it.');
    }
    
    if (!await _checkRouteAccess(routeName)) {
      debugPrint('NavigationService: Access denied for $routeName');
      return null;
    }

    if (clearStack) {
      _navigationHistory.clear();
      debugPrint('NavigationService: Pushing named and remove until: $routeName');
      return navigator?.pushNamedAndRemoveUntil(routeName, (route) => false, arguments: arguments);
    }

    if (replace) {
      _navigationHistory.removeLast();
      _navigationHistory.add(routeName);
      debugPrint('NavigationService: Pushing replacement named: $routeName');
      return navigator?.pushReplacementNamed(routeName, arguments: arguments);
    }

    _navigationHistory.add(routeName);
    debugPrint('NavigationService: Pushing named: $routeName');
    return navigator?.pushNamed(routeName, arguments: arguments);
  }

  // Navigate back
  void goBack<T extends Object?>([T? result]) {
    if (_navigationHistory.isNotEmpty) {
      _navigationHistory.removeLast();
    }
    navigator?.pop(result);
  }

  // Check if can go back
  bool canGoBack() => navigator?.canPop() ?? false;

  // Clear navigation history
  void clearHistory() => _navigationHistory.clear();

  // Get current route
  String? get currentRoute => _navigationHistory.isNotEmpty ? _navigationHistory.last : null;

  // Check route access based on authentication and role
  Future<bool> _checkRouteAccess(String routeName) async {
    // Optimization: Don't check auth for public routes
    if (_isPublicRoute(routeName)) {
      return true;
    }

    final authService = AuthService();
    // Add timeout to prevent hangs during navigation
    bool isAuthenticated = false;
    try {
       isAuthenticated = await authService.checkAuthStatus().timeout(
         const Duration(seconds: 5), 
         onTimeout: () {
            debugPrint('NavigationService: Auth check timed out after 5s');
            return false;
         }
       );
    } catch (e) {
       isAuthenticated = false;
    }

    if (!isAuthenticated) {
      // Redirect to login
      // Avoid recursive loop if already trying to go to login (covered by isPublicRoute above, but safe to keep)
      if (routeName != '/login') {
         navigateTo(AppRoutes.moduleSelection, clearStack: true);
      }
      return false;
    }

    if (isAuthenticated && !_checkRoleAccess(routeName, authService.currentUser?.role)) {
      // Show access denied or redirect to appropriate screen
      navigateTo('/unauthorized');
      return false;
    }

    return true;
  }

  // Define public routes that don't require authentication
  bool _isPublicRoute(String routeName) {
    const publicRoutes = [
      '/login', 
      '/register', 
      '/forgot-password', 
      '/module-selection',
      '/unauthorized',
      '/not-found',
      '/maintenance'
    ];
    return publicRoutes.contains(routeName);
  }

  // Check role-based access
  bool _checkRoleAccess(String routeName, UserRole? role) {
    return RouteGuards.checkRoleAccess(routeName, role);
  }

  // Handle deep links
  void handleDeepLink(String routeName, {Object? arguments}) {
    navigateTo(routeName, arguments: arguments, clearStack: true);
  }

  // Logout navigation
  Future<void> logout() async {
    final authService = AuthService();
    await authService.logout();
    clearHistory();
    navigateTo(AppRoutes.moduleSelection, clearStack: true);
  }
}
