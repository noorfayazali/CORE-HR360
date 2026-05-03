import 'package:flutter/material.dart';
import 'package:hr360/routes/app_routes.dart';
import 'package:hr360/routes/route_guards.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/screens/auth/auth_wrapper.dart';
import 'package:hr360/screens/auth/login_screen.dart';
import 'package:hr360/screens/auth/registration_screen.dart';
import 'package:hr360/screens/auth/change_password_screen.dart';
import 'package:hr360/screens/main/main_screen.dart';
import 'package:hr360/screens/employees/add_employee_screen.dart';
import 'package:hr360/screens/teams/teams_list_screen.dart';
import 'package:hr360/screens/teams/create_edit_team_screen.dart';
import 'package:hr360/screens/teams/team_details_screen.dart';
import 'package:hr360/models/team.dart';
import 'package:hr360/screens/training/training_screen.dart';
import 'package:hr360/screens/profile/profile_screen.dart';
import 'package:hr360/screens/messaging/send_message_screen.dart';
import 'package:hr360/screens/notice/notice_screen.dart';
import 'package:hr360/screens/notice/notice_board_screen.dart';
import 'package:hr360/screens/ai_chatbot_screen.dart';
import 'package:hr360/screens/advanced_analytics_screen.dart';
import 'package:hr360/screens/wellness_program_screen.dart';
import 'package:hr360/screens/settings_screen.dart';
import 'package:hr360/screens/help_support_screen.dart';
import 'package:hr360/screens/todo_management_screen.dart';
import 'package:hr360/screens/recruitment/ai_recruitment_board.dart';
import 'package:hr360/screens/recruitment/ai_resume_screening_screen.dart';
import 'package:hr360/screens/recruitment/ai_video_interview_screen.dart';
import 'package:hr360/screens/recruitment/candidate_interview_screen.dart';
import 'package:hr360/screens/ai_recruitment/interview_results_dashboard.dart';
import 'package:hr360/screens/module_selection_screen.dart';
import 'package:hr360/screens/college/college_screens.dart';

// Enterprise Features
import 'package:hr360/screens/hrd/hr_policy_management_screen.dart';
import 'package:hr360/screens/admin/system_health_dashboard.dart';
import 'package:hr360/screens/dashboard/mckinsey_alignment_dashboard.dart';
import 'package:hr360/screens/exit/resignation_management_screen.dart';
import 'package:hr360/screens/resignation/resignation_screen.dart';
import 'package:hr360/screens/learning/adaptive_learning_screen.dart';

class RouteGenerator {
  static Route<dynamic> generateRoute(RouteSettings settings) {

    // Handle null route name by defaulting to home
    final name = settings.name ?? AppRoutes.home;
    
    // Parse URI to handle query parameters on web, keeping only the path for matching
    final uri = Uri.parse(name);
    final path = uri.path;

    debugPrint('RouteGenerator: Generating route for path: $path (original: $name)');

    switch (path) {
      // Auth routes
      case AppRoutes.login:
        return _buildRoute(const LoginScreen(), settings);

      case AppRoutes.register:
        return _buildRoute(const RegistrationScreen(), settings);

      case AppRoutes.changePassword:
        return _buildRoute(const ChangePasswordScreen(), settings);

      case AppRoutes.authWrapper:
        return MaterialPageRoute(builder: (_) => const AuthWrapper());
      
      case AppRoutes.moduleSelection:
        return _buildRoute(const ModuleSelectionScreen(), settings);

      case AppRoutes.collegeDashboard:
        return _buildRoute(const CollegeDashboardScreen(), settings);
        
      case AppRoutes.atsAnalysis:
        return _buildRoute(const ATSAnalysisScreen(), settings);
        
      case AppRoutes.mockInterview:
        return _buildRoute(const MockInterviewScreen(), settings);

      // Main app routes - Shell Routes
      case AppRoutes.home:
      case AppRoutes.main:
        return _buildGuardedRoute(const MainScreen(), settings);

      case AppRoutes.dashboard:
        return _buildGuardedRoute(const MainScreen(initialRoute: AppRoutes.dashboard), settings);

      // Employee management
      case AppRoutes.employees:
        return _buildGuardedRoute(const MainScreen(initialRoute: AppRoutes.employees), settings);

      // HR modules
      case AppRoutes.attendance:
        return _buildGuardedRoute(const MainScreen(initialRoute: AppRoutes.attendance), settings);

      case AppRoutes.leaves:
        return _buildGuardedRoute(const MainScreen(initialRoute: AppRoutes.leaves), settings);

      case AppRoutes.payroll:
        return _buildGuardedRoute(const MainScreen(initialRoute: AppRoutes.payroll), settings);

      case AppRoutes.performance:
        return _buildGuardedRoute(const MainScreen(initialRoute: AppRoutes.performance), settings);

      case AppRoutes.recruitment:
        return _buildGuardedRoute(const MainScreen(initialRoute: AppRoutes.recruitment), settings);

      case AppRoutes.reports:
      // Reports is not always in main nav in my MainScreen config (only for admin), but if it is, we map it.
      // If it's not in the nav, MainScreen will default to index 0, which is Dashboard. 
      // That might be confusing if user wanted reports.
      // But MainScreen logic handles safety check.
        return _buildGuardedRoute(const MainScreen(initialRoute: AppRoutes.reports), settings);

      // Standalone Routes (Screens that push ON TOP of the shell)
      case AppRoutes.addEmployee:
        return _buildGuardedRoute(const AddEmployeeScreen(), settings);

      case AppRoutes.teams:
        return _buildGuardedRoute(const TeamsListScreen(), settings);
      
      case AppRoutes.createTeam:
        final args = settings.arguments as Map<String, dynamic>?;
        return _buildGuardedRoute(CreateEditTeamScreen(team: args?['team'] as Team?), settings);
        
      case AppRoutes.teamDetails:
        final team = (settings.arguments as Map<String, dynamic>?)?['team'] as Team;
        return _buildGuardedRoute(TeamDetailsScreen(team: team), settings);

      case AppRoutes.training:
        return _buildGuardedRoute(const TrainingScreen(), settings);

      // Profile and settings
      case AppRoutes.profile:
        return _buildGuardedRoute(const ProfileScreen(), settings);

      case AppRoutes.notice:
        return _buildRoute(const NoticeScreen(), settings);
        
      case AppRoutes.noticeBoard:
        return _buildRoute(const NoticeBoardScreen(), settings);

      case AppRoutes.messaging:
      case AppRoutes.sendMessage:
        if (path == AppRoutes.messaging) {
             return _buildRoute(const NoticeBoardScreen(), settings);
        }
        return _buildRoute(const SendMessageScreen(), settings);

      // Advanced features
      case AppRoutes.aiRecruitment:
        return _buildGuardedRoute(const AIRecruitmentBoard(), settings);

      case AppRoutes.aiResumeScreening:
        return _buildGuardedRoute(const AIResumeScreeningScreen(), settings);

      case AppRoutes.aiVideoInterview:
        return _buildGuardedRoute(const AIVideoInterviewScreen(), settings);

      case AppRoutes.interviewResults:
        return _buildGuardedRoute(const InterviewResultsDashboard(), settings);

      case AppRoutes.candidateInterview:
        return _buildRoute(const CandidateInterviewScreen(), settings);

      case AppRoutes.aiChatbot:
        return _buildGuardedRoute(const AIChatbotScreen(), settings);

      case AppRoutes.advancedAnalytics:
        return _buildGuardedRoute(const AdvancedAnalyticsScreen(), settings);

      case AppRoutes.wellnessPrograms:
        return _buildGuardedRoute(const WellnessProgramScreen(), settings);

      case AppRoutes.settings:
        return _buildGuardedRoute(const SettingsScreen(), settings);

      case AppRoutes.helpSupport:
        return _buildGuardedRoute(const HelpSupportScreen(), settings);

      case AppRoutes.todoManagement:
        return _buildGuardedRoute(const TodoManagementScreen(), settings);

      // Enterprise Features
      case AppRoutes.hrPolicies:
        return _buildGuardedRoute(const PolicyManagementScreen(), settings);
      
      case AppRoutes.systemHealth:
        return _buildGuardedRoute(const SystemHealthDashboard(), settings);
        
      case AppRoutes.mckinseyAlignment:
        return _buildGuardedRoute(const McKinseyAlignmentDashboard(), settings);

      case AppRoutes.resignationManagement:
        return _buildGuardedRoute(const ResignationManagementScreen(), settings);

      case AppRoutes.resignation:
        return _buildGuardedRoute(const ResignationScreen(), settings);

      case AppRoutes.adaptiveLearning:
        return _buildGuardedRoute(const AdaptiveLearningScreen(), settings);

      // Error routes
      case AppRoutes.unauthorized:
        return _buildRouteBuilder((context) => RouteGuards.buildUnauthorizedScreen(context), settings);

      case AppRoutes.notFound:
        return _buildRouteBuilder((context) => RouteGuards.buildNotFoundScreen(context), settings);

      case AppRoutes.maintenance:
        return _buildRouteBuilder((context) => RouteGuards.buildMaintenanceScreen(context), settings);

      default:
        debugPrint('RouteGenerator: Route not found for path: $path');
        return _buildRouteBuilder((context) => RouteGuards.buildNotFoundScreen(context), settings);
    }
  }

  static MaterialPageRoute _buildRoute(Widget screen, RouteSettings settings) {
    return MaterialPageRoute(
      builder: (context) => screen,
      settings: settings,
    );
  }

  static MaterialPageRoute _buildRouteBuilder(Widget Function(BuildContext) builder, RouteSettings settings) {
    return MaterialPageRoute(
      builder: builder,
      settings: settings,
    );
  }

  static MaterialPageRoute _buildGuardedRoute(Widget screen, RouteSettings settings) {
    return MaterialPageRoute(
      builder: (context) => FutureBuilder<Map<String, bool>>(
        future: _checkAccess(context, settings.name ?? ''),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasData) {
            final access = snapshot.data!;
            if (access['auth'] == true && access['role'] == true) {
              return screen;
            } else {
              return RouteGuards.buildUnauthorizedScreen(context);
            }
          } else {
            return RouteGuards.buildUnauthorizedScreen(context);
          }
        },
      ),
      settings: settings,
    );
  }

  static Future<Map<String, bool>> _checkAccess(BuildContext context, String routeName) async {
    final authAccess = await RouteGuards.checkAuthAccess(context, routeName);
    if (!authAccess) {
      return {'auth': false, 'role': false};
    }

    // Get current user role
    final authService = AuthService();
    await authService.initialize();
    final user = authService.currentUser;
    final roleAccess = RouteGuards.checkRoleAccess(routeName, user?.role);

    return {'auth': true, 'role': roleAccess};
  }
}
