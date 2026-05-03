import 'package:flutter/material.dart';
import 'package:hr360/routes/app_routes.dart';
import 'package:hr360/services/navigation_service.dart';

import 'package:hr360/services/auth_service.dart';

class ModuleSelectionScreen extends StatelessWidget {
  const ModuleSelectionScreen({super.key});

  void _handleModuleSelection(BuildContext context, String moduleType) {
    debugPrint('ModuleSelectionScreen: _handleModuleSelection called for $moduleType');
    try {
      final authService = AuthService();
      final user = authService.currentUser;
      debugPrint('ModuleSelectionScreen: User state: ${user != null ? "Logged In (${user.email})" : "Not Logged In"}');

      if (user != null) {
        debugPrint('ModuleSelectionScreen: User logged in, navigating to dashboard...');
        // User is already logged in, check if they need to change their password
        if (user.mustChangePassword == true) {
           NavigationService.instance.navigateTo(AppRoutes.changePassword, clearStack: true);
        } else if (moduleType == 'college') {
           NavigationService.instance.navigateTo(AppRoutes.collegeDashboard);
        } else {
           NavigationService.instance.navigateTo(AppRoutes.main);
        }
      } else {
        debugPrint('ModuleSelectionScreen: User not logged in, navigating to login with args...');
        // User is NOT logged in, go to Login with context
        NavigationService.instance.navigateTo(
          AppRoutes.login,
          arguments: {'targetModule': moduleType},
        );
      }
    } catch (e) {
      debugPrint('ModuleSelectionScreen: Error in _handleModuleSelection: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.blue.shade900, Colors.black87],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 48),
                Text(
                  'Welcome to HR360',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Select your workspace',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white70,
                      ),
                ),
                const SizedBox(height: 48),
                Expanded(
                  child: _buildModuleCard(
                    context,
                    title: 'Enterprise HR',
                    description: 'Employee Management, Payroll, and Analytics',
                    icon: Icons.business,
                    color: Colors.blueAccent,
                    onTap: () => _handleModuleSelection(context, 'enterprise'),
                  ),
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: _buildModuleCard(
                    context,
                    title: 'College Placement',
                    description: 'ATS Resume Scoring and Mock Interviews',
                    icon: Icons.school,
                    color: Colors.indigoAccent,
                    onTap: () => _handleModuleSelection(context, 'college'),
                  ),
                ),
                const SizedBox(height: 48),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModuleCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            debugPrint('ModuleSelectionScreen: Tapped card "$title"');
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 40),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios, color: Colors.white.withValues(alpha: 0.5)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
