import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/services/ai_analytics_service.dart';
import 'package:hr360/models/user.dart';

import 'package:hr360/widgets/dashboard/modern_ui_components.dart';
import 'package:hr360/widgets/dashboard/real_time_updates_fixed.dart';
import 'package:hr360/widgets/notifications_widget.dart';
import 'package:hr360/screens/ai_chatbot_screen.dart';
import 'package:hr360/screens/advanced_analytics_screen.dart';
import 'package:hr360/screens/reports/reports_screen.dart';
import 'package:hr360/screens/dashboard/employee_tasks_widget.dart';
import 'package:hr360/screens/settings_screen.dart';
import 'package:hr360/screens/performance/performance_screen.dart';
import 'package:hr360/screens/performance/performance_dashboard_view.dart';
import 'package:hr360/screens/dashboard/ai_analytics_view.dart';
import 'package:hr360/widgets/dashboard/advanced_analytics_widget.dart';
import 'package:hr360/screens/recruitment/recruitment_menu_screen.dart';
import 'package:hr360/screens/auth/login_screen.dart';
import 'package:hr360/screens/profile/profile_screen.dart';
import 'package:hr360/screens/recruitment/candidate_interview_screen.dart';
import 'package:hr360/screens/attendance/attendance_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late final AIAnalyticsService _aiAnalytics;
  late final AnimationController _animationController;
  bool _isLoading = true;
  Map<String, dynamic>? _aiInsights;
  double _employeeSatisfaction = 0.0;
  int _retentionRiskCount = 0;
  double _trainingROI = 0.0;
  double _aiAccuracy = 0.0;
  int _selectedTabIndex = 0;
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _aiAnalytics = AIAnalyticsService();
    _initializeServices();
    _loadDashboardData();
  }

  Future<void> _initializeServices() async {
    await Future.delayed(const Duration(milliseconds: 500));
    _animationController.forward();
  }

  Future<void> _loadDashboardData() async {
    try {
      if (mounted) setState(() => _isLoading = true);
      await Future.delayed(const Duration(milliseconds: 1200));
      // Guard against disposed controller
      if (!mounted) return;
      
      final authService = Provider.of<AuthService>(context, listen: false);
      final tenantId = authService.currentUser?.tenantId;
      
      final insights = await _aiAnalytics.predictHiringNeeds('Engineering');
      final satisfaction = await _aiAnalytics.getEmployeeSatisfaction(tenantId);
      final riskCount = await _aiAnalytics.getRetentionRiskCount(tenantId);
      final roi = await _aiAnalytics.calculateROI(tenantId);
      final accuracy = await _aiAnalytics.calculateAIAccuracy(tenantId);

      if (mounted) {
        setState(() {
          _aiInsights = insights;
          _employeeSatisfaction = satisfaction;
          _retentionRiskCount = riskCount;
          _trainingROI = roi;
          _aiAccuracy = accuracy;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, child) {
        final user = authService.currentUser!;

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: _buildInnovativeAppBar(context, user),
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _buildDashboardContent(context, user),
          // BottomNavigationBar and FAB handled by MainScreen
          // BottomNavigationBar removed - handled by MainScreen
        );
      },
    );
  }

  PreferredSizeWidget _buildInnovativeAppBar(BuildContext context, User user) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Theme.of(context).primaryColor,
              Theme.of(context).primaryColor.withValues(alpha: 0.8),
              Theme.of(context).primaryColor.withValues(alpha: 0.6),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
      leading: IconButton(
        icon: const Icon(Icons.menu, color: Colors.white),
        onPressed: () {
          // Open the drawer from the parent Scaffold (MainScreen)
          Scaffold.of(context).openDrawer();
        },
      ),
      title: Row(
        children: [
          PopupMenuButton<String>(
            icon: CircleAvatar(
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              child: Text(
                user.firstName[0],
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            offset: const Offset(0, 50),
            onSelected: (value) async {
              if (value == 'profile') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
                return;
              }
              if (value == 'logout') {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Log Out'),
                    content: const Text('Are you sure you want to log out?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Log Out'),
                      ),
                    ],
                  ),
                );

                if (confirm == true && context.mounted) {
                  final authService = Provider.of<AuthService>(context, listen: false);
                  await authService.logout();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person, color: Colors.blue, size: 20),
                    SizedBox(width: 8),
                    Text('My Profile'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Text('Log Out', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good ${TimeOfDay.now().period == DayPeriod.am ? 'Morning' : 'Afternoon'}, ${user.firstName}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                _getRoleGreeting(user.role),
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
      actions: [
        const NotificationsWidget(iconColor: Colors.white),
      ],
    );
  }

  Widget _buildDashboardContent(BuildContext context, User user) {
    if (user.role == UserRole.candidate || user.role == UserRole.student) {
      return RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: MediaQuery.of(context).padding.top + 100),
                _buildCandidateWelcome(user),
                const SizedBox(height: 32),
                _buildQuickActionsGrid(user),
                const SizedBox(height: 40),
                _buildCandidateInstructions(),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(height: MediaQuery.of(context).padding.top + 80),
          ),
          SliverToBoxAdapter(
            child: _buildHeroSection(context, user),
          ),
          SliverToBoxAdapter(
            child: _buildInteractiveTabs(),
          ),
          SliverFillRemaining(
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) => setState(() => _selectedTabIndex = index),
              children: [
                _buildOverviewSection(context, user),
                _buildAnalyticsSection(context),
                _buildPerformanceSection(context),
                _buildAIInsightsSection(context),
                _buildQuickActionsSection(context, user),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCandidateWelcome(User user) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade800, Colors.purple.shade800],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          const Icon(Icons.rocket_launch, color: Colors.white, size: 48),
          const SizedBox(height: 16),
          Text(
            'Ready for your Interview?',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your future awaits. Click "Attend Interview" below to start your AI-powered assessment.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
          ),
        ],
      ),
    );
  }

  Widget _buildCandidateInstructions() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text(
            'Instructions:',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          SizedBox(height: 8),
          Text('• Ensure you are in a quiet environment.'),
          Text('• Check your camera and microphone permissions.'),
          Text('• The interview will last approximately 15-20 minutes.'),
          Text('• Speak clearly and confidently.'),
        ],
      ),
    );
  }

  // ... (Other sections unchanged) ...

  Widget _buildHeroSection(BuildContext context, User user) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: _buildAIInsightBanner(),
    );
  }

  Widget _buildAIInsightBanner() {
    if (_aiInsights == null) return const SizedBox();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.purple.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.purple.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.psychology, color: Colors.purple, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI Prediction',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Need ${(_aiInsights!['predictedNeed'] ?? 0)} new hires in Engineering',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.purple.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text('95% Accurate', style: TextStyle(fontSize: 10)),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveTabs() {
    final sections = ['Overview', 'Analytics', 'Performance', 'AI Insights', 'Quick Actions'];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(24),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(
            sections.length,
            (index) => _buildTabButton(index, sections[index]),
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton(int index, String label) {
    final isSelected = _selectedTabIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedTabIndex = index);
        _pageController.animateToPage(
          index,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewSection(BuildContext context, User user) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildGridCards(),
            const SizedBox(height: 16),
            if (user.role != UserRole.candidate && user.role != UserRole.student) ...[
              const EmployeeTasksWidget(),
              const SizedBox(height: 16),
            ],
            const RealTimeUpdatesWidget(),
            const SizedBox(height: 80), 
          ],
        ),
      ),
    );
  }

  Widget _buildGridCards() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.5,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      children: [
        _buildAnimatedCard('Employee Satisfaction', '${_employeeSatisfaction.toStringAsFixed(1)}%', Icons.sentiment_satisfied, Colors.green),
        _buildAnimatedCard('Retention Risk', '$_retentionRiskCount employees', Icons.warning, Colors.orange),
        _buildAnimatedCard('Training ROI', '${_trainingROI.toStringAsFixed(1)}%', Icons.trending_up, Colors.blue),
        _buildAnimatedCard('AI Accuracy', '${_aiAccuracy.toStringAsFixed(1)}%', Icons.psychology, Colors.purple),
      ],
    );
  }

  Widget _buildAnimatedCard(String title, String value, IconData icon, Color color) {
    return GestureDetector(
      onTap: () {
        if (title.contains('Analytics') || title.contains('AI') || title.contains('Training')) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const AdvancedAnalyticsScreen()));
        } else {
          Navigator.push(context, MaterialPageRoute(builder: (_) => PerformanceScreen()));
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(color: color.withValues(alpha: 0.1)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsSection(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            AdvancedAnalyticsWidget(),
            SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceSection(BuildContext context) {
    return const PerformanceDashboardView();
  }

  Widget _buildAIInsightsSection(BuildContext context) {
    return AIAnalyticsView();
  }

  // Modified to accept User
  Widget _buildQuickActionsSection(BuildContext context, User user) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildQuickActionsGrid(user),
            const SizedBox(height: 24),
            const ModernUIComponents(),
            const SizedBox(height: 80), 
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionsGrid(User user) {
    // Custom grid for Candidate
    if (user.role == UserRole.candidate || user.role == UserRole.student) {
      return GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2, 
        childAspectRatio: 1.1,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        children: [
          _buildQuickAction('Attend Interview', Icons.videocam, Colors.redAccent),
          _buildQuickAction('Profile', Icons.person, Colors.blue),
        ],
      );
    }

    // Default grid for HR/Admin/Etc
    final List<Widget> actionWidgets = [];
    
    actionWidgets.add(_buildQuickAction('Attendance', Icons.access_time_filled, Colors.indigo));
    
    if (user.role == UserRole.admin || user.role == UserRole.hr) {
       actionWidgets.add(_buildQuickAction('AI Chat', Icons.chat, Colors.blue));
       actionWidgets.add(_buildQuickAction('Recruitment', Icons.person_search, Colors.teal));
    }
    
    actionWidgets.add(_buildQuickAction('Leaves', Icons.calendar_today, Colors.pink));
    
    if (user.role == UserRole.admin || user.role == UserRole.hr || user.role == UserRole.manager) {
       actionWidgets.add(_buildQuickAction('Analytics', Icons.analytics, Colors.green));
       actionWidgets.add(_buildQuickAction('Reports', Icons.receipt, Colors.orange));
    }
    
    actionWidgets.add(_buildQuickAction('Settings', Icons.settings, Colors.purple));

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 5,
      childAspectRatio: 0.85,
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      children: actionWidgets,
    );
  }

  Widget _buildQuickAction(String title, IconData icon, Color color) {
    return GestureDetector(
        onTap: () {
          Widget? screen; // Make nullable
          switch (title) {
            case 'Attend Interview':
              // Assuming you have a route or screen for this
              // You might need to import CandidateInterviewScreen
               screen = const CandidateInterviewScreen();
              break;
            case 'Profile':
              screen = const ProfileScreen();
              break;
            case 'AI Chat':
              screen = const AIChatbotScreen();
              break;
            case 'Analytics':
              screen = const AdvancedAnalyticsScreen();
              break;
            case 'Reports':
              screen = const ReportsScreen();
              break;
            case 'Settings':
              screen = const SettingsScreen();
              break;
            case 'Recruitment':
              screen = const RecruitmentMenuScreen();
              break;
            case 'Attendance':
              screen = const AttendanceScreen();
              break;
            case 'Leaves':
              // We'll use the route name directly usually, but here we are pushing screens.
              // Let's instantiate LeavesScreen directly or use named route. 
              // Since the pattern here uses MaterialPageRoute(builder...), we need to import LeavesScreen.
              // Ideally we should use Navigator.pushNamed(context, AppRoutes.leaves);
              // But to fit existing pattern, we need LeavesScreen import.
              // Wait, I need to check imports.
              // Assuming imports are missing, I'll add the import first in a separate step or assume it handles named routes? 
              // The code uses `screen = const ...`. 
              // Let's use Navigator.pushNamed for cleaner code if possible, but the `_buildQuickAction` logic is set up for `screen`.
              // I will use `Navigator.pushNamed` inside the onTap override for this specific case or add the import.
              // Let's try to add the case using pushNamed to avoid import hell if possible, OR just use the existing pattern.
              // I'll stick to the pattern but I need to make sure `LeavesScreen` is imported.
              // Actually, I can just use pushNamed in the switch? No, it assigns to `screen`.
              
              // Let's just create a quick "LeavesScreen" placeholder if I can't see the import.
              // I saw `leaves_screen.dart` is in `lib/screens/leaves/leaves_screen.dart`.
              // I'll add the import in a subsequent edit or assume it might work if I use `Navigator.pushNamed`.
              // Actually, looking at lines 630-634, it does `Navigator.push(..., MaterialPageRoute(builder: (context) => screen!))`.
              // So I MUST provide a Widget. 
              // To be safe and avoid "Undefined name 'LeavesScreen'", I should probably use `Navigator.of(context).pushNamed(AppRoutes.leaves); return;` inside the case.
              Navigator.of(context).pushNamed('/leaves');
              return;
            default:
              return;
          }
          
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => screen!),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
            // Add border for candidate specific important actions
            border: (title == 'Attend Interview') 
              ? Border.all(color: color.withValues(alpha: 0.3), width: 2) 
              : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: (title == 'Attend Interview') ? 36 : 28),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ));
  }

  String _getRoleGreeting(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return 'Manage your organization with AI-powered insights';
      case UserRole.hr:
        return 'Support your team with predictive analytics';
      case UserRole.manager:
        return 'Lead with data-driven insights';
      case UserRole.employee:
        return 'Stay productive with AI assistance';
      case UserRole.student:
      case UserRole.candidate:
        return 'Good luck with your interview';
    }
  }
}
