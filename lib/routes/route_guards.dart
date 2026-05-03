import 'package:flutter/material.dart';
import 'package:hr360/models/user.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/routes/app_routes.dart';

class RouteGuards {
  static Future<bool> checkAuthAccess(BuildContext context, String routeName) async {
    final authService = AuthService();
    // Ensure the auth service is properly initialized with database
    await authService.initialize();
    final isAuthenticated = await authService.checkAuthStatus();

    if (!isAuthenticated && !AppRoutes.isAuthRoute(routeName)) {
      // Redirect to login
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushReplacementNamed(AppRoutes.login);
      });
      return false;
    }

    return true;
  }

  static bool checkRoleAccess(String routeName, UserRole? userRole) {
    debugPrint('RouteGuards: Checking access for route: $routeName, Role: $userRole');
    if (userRole == null) {
      debugPrint('RouteGuards: Access denied - User role is null');
      return false;
    }

    // Define role-based access control
    final Map<UserRole, List<String>> rolePermissions = {
      UserRole.admin: [
        AppRoutes.dashboard,
        AppRoutes.main,
        AppRoutes.employees,
        AppRoutes.addEmployee,
        AppRoutes.editEmployee,
        AppRoutes.employeeDetails,
        AppRoutes.attendance,
        AppRoutes.leaves,
        AppRoutes.payroll,
        AppRoutes.performance,
        AppRoutes.recruitment,
        AppRoutes.reports,
        AppRoutes.training,
        AppRoutes.messaging,
        AppRoutes.notice,
        AppRoutes.profile,
        AppRoutes.settings,
        AppRoutes.aiRecruitment,
        AppRoutes.aiResumeScreening,
        AppRoutes.aiVideoInterview,
        AppRoutes.advancedAnalytics,
        AppRoutes.wellnessPrograms,
        AppRoutes.aiChatbot,
        AppRoutes.interviewResults,
        AppRoutes.collegeDashboard,
        AppRoutes.atsAnalysis,
        AppRoutes.mockInterview,
        AppRoutes.adaptiveLearning,
        AppRoutes.hrPolicies,
        AppRoutes.systemHealth,
        AppRoutes.mckinseyAlignment,
        AppRoutes.resignationManagement,
        AppRoutes.resignation,
        AppRoutes.changePassword,
      ],
      UserRole.hr: [
        AppRoutes.dashboard,
        AppRoutes.main,
        AppRoutes.employees,
        AppRoutes.addEmployee,
        AppRoutes.editEmployee,
        AppRoutes.employeeDetails,
        AppRoutes.attendance,
        AppRoutes.leaves,
        AppRoutes.payroll,
        AppRoutes.performance,
        AppRoutes.recruitment,
        AppRoutes.reports,
        AppRoutes.training,
        AppRoutes.messaging,
        AppRoutes.notice,
        AppRoutes.profile,
        AppRoutes.settings,
        AppRoutes.aiRecruitment,
        AppRoutes.aiResumeScreening,
        AppRoutes.aiVideoInterview,
        AppRoutes.advancedAnalytics,
        AppRoutes.wellnessPrograms,
        AppRoutes.aiChatbot,
        AppRoutes.interviewResults,
        AppRoutes.collegeDashboard,
        AppRoutes.atsAnalysis,
        AppRoutes.mockInterview,
        AppRoutes.adaptiveLearning,
        AppRoutes.hrPolicies,
        AppRoutes.systemHealth,
        AppRoutes.mckinseyAlignment,
        AppRoutes.resignationManagement,
        AppRoutes.resignation,
        AppRoutes.changePassword,
      ],
      UserRole.manager: [
        AppRoutes.dashboard,
        AppRoutes.main,
        AppRoutes.employees,
        AppRoutes.editEmployee,
        AppRoutes.employeeDetails,
        AppRoutes.attendance,
        AppRoutes.leaves,
        AppRoutes.performance,
        AppRoutes.reports,
        AppRoutes.messaging,
        AppRoutes.profile,
        AppRoutes.settings,
        AppRoutes.collegeDashboard,
        AppRoutes.atsAnalysis,
        AppRoutes.mockInterview,
        AppRoutes.changePassword,
        AppRoutes.resignation,
        AppRoutes.teams,
        AppRoutes.createTeam,
        AppRoutes.teamDetails,
      ],
      UserRole.employee: [
        AppRoutes.dashboard,
        AppRoutes.main,
        AppRoutes.attendance,
        AppRoutes.leaves,
        AppRoutes.payroll,
        AppRoutes.performance,
        AppRoutes.messaging,
        AppRoutes.notice,
        AppRoutes.profile,
        AppRoutes.settings,
        AppRoutes.collegeDashboard,
        AppRoutes.atsAnalysis,
        AppRoutes.mockInterview,
        AppRoutes.changePassword,
        AppRoutes.resignation,
      ],
      UserRole.candidate: [
        AppRoutes.home,
        AppRoutes.main,
        AppRoutes.dashboard,
        AppRoutes.profile,
        AppRoutes.settings,
        AppRoutes.candidateInterview,
        AppRoutes.collegeDashboard,
        AppRoutes.atsAnalysis,
        AppRoutes.mockInterview,
      ],
    };

    final allowedRoutes = rolePermissions[userRole] ?? [];
    return allowedRoutes.contains(routeName);
  }

  static Widget buildUnauthorizedScreen(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.lock_outline,
              size: 80,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            const Text(
              'Access Denied',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'You do not have permission to access this page.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                final authService = AuthService();
                if (authService.currentUser?.role == UserRole.candidate) {
                   Navigator.of(context).pushReplacementNamed(AppRoutes.collegeDashboard);
                } else {
                   Navigator.of(context).pushReplacementNamed(AppRoutes.dashboard);
                }
              },
              child: const Text('Go to Dashboard'),
            ),
          ],
        ),
      ),
    );
  }

  static Widget buildNotFoundScreen(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 80,
              color: Colors.orange,
            ),
            const SizedBox(height: 16),
            const Text(
              'Page Not Found',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'The page you are looking for does not exist.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pushReplacementNamed(AppRoutes.dashboard);
              },
              child: const Text('Go to Dashboard'),
            ),
          ],
        ),
      ),
    );
  }

  static Widget buildMaintenanceScreen(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.build,
              size: 80,
              color: Colors.blue,
            ),
            const SizedBox(height: 16),
            const Text(
              'Under Maintenance',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'This feature is currently under maintenance.\nPlease try again later.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pushReplacementNamed(AppRoutes.dashboard);
              },
              child: const Text('Go to Dashboard'),
            ),
          ],
        ),
      ),
    );
  }
}

// Global navigator key for route guards
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
