import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/services/navigation_service.dart';
import 'package:hr360/models/user.dart';
import 'package:hr360/routes/app_routes.dart';
import 'package:hr360/screens/dashboard/dashboard_screen.dart';
import 'package:hr360/screens/employees/employees_screen.dart';
import 'package:hr360/screens/attendance/attendance_screen.dart';
import 'package:hr360/screens/leaves/leaves_screen.dart';
import 'package:hr360/screens/payroll/payroll_screen.dart';
import 'package:hr360/screens/recruitment/recruitment_screen.dart';
import 'package:hr360/screens/performance/performance_screen.dart';
import 'package:hr360/screens/profile/profile_screen.dart';
import 'package:hr360/screens/recruitment/candidate_interview_screen.dart';
import 'package:hr360/screens/ai_chatbot_screen.dart';
import 'package:hr360/screens/messaging/inbox_screen.dart'; // Added
import 'package:hr360/screens/notice/notice_board_screen.dart';

import 'package:hr360/services/notifications_service.dart';

class MainScreen extends StatefulWidget {
  final String? initialRoute;
  
  const MainScreen({super.key, this.initialRoute});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  bool _initialized = false;
  String? _lastUserId;

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, child) {
        if (!authService.isAuthenticated) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            NavigationService.instance.navigateTo(AppRoutes.login, clearStack: true);
          });
          return const SizedBox.shrink();
        }

        final user = authService.currentUser!;
        
        // Initialize notifications listener for this user
        if (_lastUserId != user.id) {
          _lastUserId = user.id;
          Provider.of<NotificationsService>(context, listen: false).listenToNotifications(user.id);
        }

        debugPrint('MainScreen: Building for user ${user.email} with role ${user.role}');
        final menuItems = _getMenuItems(user.role);
        debugPrint('MainScreen: Generated ${menuItems.length} menu items');
        
        // Handle initial route deep linking
        if (!_initialized && widget.initialRoute != null) {
          int index = menuItems.indexWhere((item) => item.route == widget.initialRoute);
          if (index != -1) {
             // We need to delay the state update if it's during build, 
             // but since we are setting a local variable _selectedIndex which is read immediately in IndexedStack,
             // it is fine to set it here purely for rendering?
             // No, updating state during build is bad.
             // But we are just reading it.
             _selectedIndex = index;
          }
          _initialized = true;
        }
        
        // Safety check for index
        if (_selectedIndex >= menuItems.length) {
          _selectedIndex = 0;
        }

        return PopScope(
          canPop: _selectedIndex == 0,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            setState(() => _selectedIndex = 0);
          },
          child: Scaffold(
            extendBody: true, // Allows content to flow behind the floating nav bar
            drawer: _buildDrawer(context, user),
            body: IndexedStack(
              index: _selectedIndex,
              children: menuItems.map((item) {
                return item.screen;
              }).toList(),
            ),
            bottomNavigationBar: _buildModernBottomNav(menuItems),
            floatingActionButton: (user.role == UserRole.admin || user.role == UserRole.hr) && _selectedIndex == 1 // Only show on Employees tab (example)
                ? FloatingActionButton(
                    onPressed: () {
                      if (_selectedIndex == 0) {
                         Navigator.push(context, MaterialPageRoute(builder: (_) => const AIChatbotScreen()));
                      } else {
                        NavigationService.instance.navigateTo(AppRoutes.addEmployee);
                      }
                    },
                    backgroundColor: _selectedIndex == 0 ? Colors.purple : Theme.of(context).primaryColor,
                    heroTag: 'main_screen_fab',
                    child: Icon(_selectedIndex == 0 ? Icons.smart_toy : Icons.add, color: Colors.white),
                    // Only show label for AI Assistant if extended behavior is desired, keeping it compact for now or checking implementation
                  )
                : (_selectedIndex == 0 
                    ? FloatingActionButton.extended(
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const AIChatbotScreen()));
                        },
                        backgroundColor: Colors.purple,
                        icon: const Icon(Icons.smart_toy, color: Colors.white),
                        label: const Text('AI Assistant', style: TextStyle(color: Colors.white)),
                        heroTag: 'main_screen_fab',
                      ) 
                    : null),
            floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          ),
        );
      },
    );
  }

  Widget _buildModernBottomNav(List<MenuItem> menuItems) {
    return Container(
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(menuItems.length, (index) {
              final item = menuItems[index];
              final isSelected = _selectedIndex == index;
              return GestureDetector(
                onTap: () => setState(() => _selectedIndex = index),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: EdgeInsets.symmetric(
                    horizontal: isSelected ? 16 : 8, 
                    vertical: 8
                  ),
                  decoration: isSelected 
                      ? BoxDecoration(
                          color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        )
                      : null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.icon,
                        color: isSelected ? Theme.of(context).primaryColor : Colors.grey,
                        size: 24,
                      ),
                      if (isSelected) ...[
                        const SizedBox(width: 8),
                        Text(
                          item.title,
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, User user) {
    return Drawer(
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
        ),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).primaryColor,
                    Colors.purple.shade400,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                child: Text(
                  user.firstName[0].toUpperCase(),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ),
              accountName: Text(
                '${user.firstName} ${user.lastName}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              accountEmail: Text('${user.email} (${user.role.name.toUpperCase()})'),
            ),
            ..._buildAdvancedFeatures(context, user.role),
            const Divider(),
            if (user.role == UserRole.manager)
              ListTile(
                leading: const Icon(Icons.group_work_outlined),
                title: const Text('Manage Teams'),
                onTap: () {
                  Navigator.pop(context);
                  NavigationService.instance.navigateTo(AppRoutes.teams);
                },
              ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Settings'),
              onTap: () {
                Navigator.pop(context);
                NavigationService.instance.navigateTo(AppRoutes.settings);
              },
            ),
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text('Help & Support'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Help & Support coming soon')),
                );
              },
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton.icon(
                onPressed: () async {
                  await NavigationService.instance.logout();
                },
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Logout'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildAdvancedFeatures(BuildContext context, UserRole role) {
    if (role != UserRole.admin && role != UserRole.hr) return [];
    
    return [
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Text(
          'AI FEATURES',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
            letterSpacing: 1.2,
          ),
        ),
      ),
      _buildDrawerItem(Icons.smart_toy_outlined, 'AI Recruitment', AppRoutes.aiRecruitment, Colors.purple),
      _buildDrawerItem(Icons.analytics_outlined, 'Advanced Analytics', AppRoutes.advancedAnalytics, Colors.blue),
      _buildDrawerItem(Icons.health_and_safety_outlined, 'Wellness Programs', AppRoutes.wellnessPrograms, Colors.green),
      _buildDrawerItem(Icons.chat_bubble_outline, 'AI Chatbot', AppRoutes.aiChatbot, Colors.orange),

      const Padding(
        padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
        child: Text(
          'ENTERPRISE FEATURES',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
            letterSpacing: 1.2,
          ),
        ),
      ),
      _buildDrawerItem(Icons.policy_outlined, 'HR Policies', AppRoutes.hrPolicies, Colors.teal),
      _buildDrawerItem(Icons.monitor_heart_outlined, 'System Health', AppRoutes.systemHealth, Colors.redAccent),
      _buildDrawerItem(Icons.stacked_line_chart_outlined, 'McKinsey 7-S', AppRoutes.mckinseyAlignment, Colors.indigo),
      _buildDrawerItem(Icons.exit_to_app_outlined, 'Resignation Mgt', AppRoutes.resignationManagement, Colors.brown),
      _buildDrawerItem(Icons.psychology_outlined, 'Adaptive Learning', AppRoutes.adaptiveLearning, Colors.deepPurple),
    ];
  }

  Widget _buildDrawerItem(IconData icon, String title, String route, Color color) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title),
      onTap: () {
        Navigator.pop(context);
        NavigationService.instance.navigateTo(route);
      },
    );
  }

  List<MenuItem> _getMenuItems(UserRole role) {
    // Limited items to fit in bottom bar (max 4-5)
    switch (role) {
      case UserRole.admin:
      case UserRole.hr:
        return [
          MenuItem('Home', Icons.home_filled, const DashboardScreen(), AppRoutes.dashboard),
          MenuItem('People', Icons.people_alt_outlined, const EmployeesScreen(), AppRoutes.employees),
          MenuItem('Leaves', Icons.calendar_today_outlined, const LeavesScreen(), AppRoutes.leaves),
          MenuItem('Recruit', Icons.person_add_outlined, const RecruitmentScreen(), AppRoutes.recruitment),
          MenuItem('Payroll', Icons.account_balance_wallet_outlined, const PayrollScreen(), AppRoutes.payroll),
          MenuItem('Messages', Icons.message_outlined, const InboxScreen(), '/messages'),
          MenuItem('Notices', Icons.notifications_none, const NoticeBoardScreen(), '/notices'),
        ];
      case UserRole.manager:
        return [
          MenuItem('Home', Icons.home_filled, const DashboardScreen(), AppRoutes.dashboard),
          MenuItem('Team', Icons.people_outline, const EmployeesScreen(), AppRoutes.employees), // Will need to filter for team
          MenuItem('Leaves', Icons.calendar_today_outlined, const LeavesScreen(), AppRoutes.leaves),
          MenuItem('Perf', Icons.trending_up, const PerformanceScreen(), AppRoutes.performance),
          MenuItem('Messages', Icons.message_outlined, const InboxScreen(), '/messages'),
          MenuItem('Notices', Icons.notifications_none, const NoticeBoardScreen(), '/notices'),
        ];
      case UserRole.employee:
        return [
          MenuItem('Home', Icons.home_filled, const DashboardScreen(), AppRoutes.dashboard),
          MenuItem('Attendance', Icons.access_time, const AttendanceScreen(), AppRoutes.attendance),
          MenuItem('Leaves', Icons.calendar_today_outlined, const LeavesScreen(), AppRoutes.leaves),
          MenuItem('Payslips', Icons.receipt_long_outlined, const PayrollScreen(), AppRoutes.payroll),
          MenuItem('Messages', Icons.message_outlined, const InboxScreen(), '/messages'),
          MenuItem('Notices', Icons.notifications_none, const NoticeBoardScreen(), '/notices'),
        ];
      case UserRole.student:
      case UserRole.candidate:
        return [
          MenuItem('Dashboard', Icons.dashboard_outlined, const DashboardScreen(), AppRoutes.dashboard),
          MenuItem('Interviews', Icons.video_camera_front_outlined, const CandidateInterviewScreen(), AppRoutes.candidateInterview),
          MenuItem('Profile', Icons.person_outline, const ProfileScreen(), AppRoutes.profile),
          MenuItem('Messages', Icons.message_outlined, const InboxScreen(), '/messages'),
          MenuItem('Notices', Icons.notifications_none, const NoticeBoardScreen(), '/notices'),
        ];
    }
  }
}

class MenuItem {
  final String title;
  final IconData icon;
  final Widget screen;
  final String route;

  MenuItem(this.title, this.icon, this.screen, this.route);
}
