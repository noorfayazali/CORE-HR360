class AppRoutes {
  // Auth routes
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String changePassword = '/change-password';
  static const String authWrapper = '/auth-wrapper';

  static const String moduleSelection = '/module-selection';
  
  // College Module routes
  static const String collegeDashboard = '/college-dashboard';
  static const String atsAnalysis = '/college/ats-analysis';
  static const String mockInterview = '/college/mock-interview';

  // Main app routes
  static const String home = '/';
  static const String main = '/main';
  static const String dashboard = '/dashboard';

  // Employee management
  static const String employees = '/employees';
  static const String addEmployee = '/employees/add';
  static const String editEmployee = '/employees/edit';
  static const String employeeDetails = '/employees/details';

  // Team management
  static const String teams = '/teams';
  static const String createTeam = '/teams/create';
  static const String teamDetails = '/teams/details';

  // HR modules
  static const String attendance = '/attendance';
  static const String leaves = '/leaves';
  static const String payroll = '/payroll';
  static const String performance = '/performance';
  static const String recruitment = '/recruitment';
  static const String reports = '/reports';
  static const String training = '/training';

  // Profile and settings
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String helpSupport = '/help-support';
  static const String notifications = '/notifications';

  // Messaging and communication
  static const String messaging = '/messaging';
  static const String sendMessage = '/messaging/send';
  static const String notice = '/notice';
  static const String noticeBoard = '/notice-board';

  // Advanced features
  static const String aiRecruitment = '/ai-recruitment';
  static const String aiResumeScreening = '/ai-recruitment/resume-screening';
  static const String aiVideoInterview = '/ai-recruitment/video-interview';
  static const String candidateInterview = '/candidate-interview';
  static const String interviewResults = '/ai-recruitment/interview-results';
  static const String advancedAnalytics = '/advanced-analytics';
  static const String wellnessPrograms = '/wellness-programs';
  static const String aiChatbot = '/ai-chatbot';

  // Enterprise Features
  static const String hrPolicies = '/hr-policies';
  static const String systemHealth = '/system-health';
  static const String mckinseyAlignment = '/mckinsey-alignment';
  static const String resignationManagement = '/resignation-management';
  static const String resignation = '/resignation';
  static const String adaptiveLearning = '/adaptive-learning';

  // Error and utility routes
  static const String unauthorized = '/unauthorized';
  static const String notFound = '/not-found';
  static const String maintenance = '/maintenance';
  static const String todoManagement = '/todo_management';

  // Helper methods
  static bool isAuthRoute(String route) {
    return [login, register, forgotPassword, changePassword, moduleSelection].contains(route);
  }

  static bool isMainRoute(String route) {
    return [dashboard, employees, attendance, leaves, payroll, performance, recruitment, reports].contains(route);
  }

  static bool isAdvancedRoute(String route) {
    return [
      aiRecruitment, advancedAnalytics, wellnessPrograms, aiChatbot,
      hrPolicies, systemHealth, mckinseyAlignment, resignationManagement, resignation, adaptiveLearning
    ].contains(route);
  }

  static String getRouteTitle(String route) {
    switch (route) {
      case dashboard:
        return 'Dashboard';
      case employees:
        return 'Employees';
      case teams:
        return 'Teams';
      case createTeam:
        return 'Create Team';
      case teamDetails:
        return 'Team Details';
      case attendance:
        return 'Attendance';
      case leaves:
        return 'Leaves';
      case payroll:
        return 'Payroll';
      case performance:
        return 'Performance';
      case recruitment:
        return 'Recruitment';
      case reports:
        return 'Reports';
      case training:
        return 'Training';
      case profile:
        return 'Profile';
      case settings:
        return 'Settings';
      case helpSupport:
        return 'Help & Support';
      case notifications:
        return 'Notifications';
      case messaging:
        return 'Messaging';
      case notice:
        return 'Notice Board';
      case aiRecruitment:
        return 'AI Recruitment';
      case advancedAnalytics:
        return 'Advanced Analytics';
      case wellnessPrograms:
        return 'Wellness Programs';
      case aiChatbot:
        return 'AI Chatbot';
      case hrPolicies:
        return 'HR Policies';
      case systemHealth:
        return 'System Health';
      case mckinseyAlignment:
        return 'McKinsey 7-S Alignment';
      case resignationManagement:
        return 'Resignation Management';
      case resignation:
        return 'Submit Resignation';
      case adaptiveLearning:
        return 'Adaptive Learning';
      default:
        return 'HR360';
    }
  }
}
