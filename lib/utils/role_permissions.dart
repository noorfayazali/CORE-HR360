import 'package:hr360/models/user.dart';

class RolePermissions {
  // Returns true if the user has the required permission
  
  static bool canAccessFullSystem(User user) {
    return user.role == UserRole.admin;
  }

  static bool canManageEmployees(User user) {
    return user.role == UserRole.admin || user.role == UserRole.hr;
  }

  static bool canManageRecruitment(User user) {
    return user.role == UserRole.admin || user.role == UserRole.hr;
  }

  static bool canManagePayroll(User user) {
    return user.role == UserRole.admin || user.role == UserRole.hr;
  }

  static bool canViewAnalytics(User user) {
    return user.role == UserRole.admin || user.role == UserRole.hr;
  }

  static bool canManageAttendance(User user) {
    return user.role == UserRole.admin || user.role == UserRole.hr;
  }

  static bool canManageNotices(User user) {
    return user.role == UserRole.admin || user.role == UserRole.hr;
  }

  static bool canViewTeamMembers(User user) {
    return user.role == UserRole.admin || user.role == UserRole.manager;
  }

  static bool canApproveLeaves(User user) {
    return user.role == UserRole.admin || user.role == UserRole.hr || user.role == UserRole.manager;
  }

  static bool canMonitorTeamAttendance(User user) {
    return user.role == UserRole.admin || user.role == UserRole.hr || user.role == UserRole.manager;
  }

  static bool canApplyLeave(User user) {
    return user.role == UserRole.admin || user.role == UserRole.hr || user.role == UserRole.manager || user.role == UserRole.employee;
  }

  static bool canViewOwnPayslip(User user) {
    return user.role == UserRole.employee || user.role == UserRole.manager || user.role == UserRole.hr || user.role == UserRole.admin;
  }

  static bool canMarkOwnAttendance(User user) {
    return user.role == UserRole.employee || user.role == UserRole.manager || user.role == UserRole.hr || user.role == UserRole.admin;
  }

  static bool canAccessLearningModules(User user) {
    return user.role == UserRole.employee || user.role == UserRole.student || user.role == UserRole.admin || user.role == UserRole.hr;
  }

  static bool canViewNotices(User user) {
    return user.role == UserRole.employee || user.role == UserRole.admin || user.role == UserRole.hr || user.role == UserRole.manager || user.role == UserRole.student;
  }

  static bool canAccessInterviews(User user) {
    return user.role == UserRole.candidate || user.role == UserRole.hr || user.role == UserRole.admin;
  }

  static bool canAccessCollegeModule(User user) {
    return user.role == UserRole.student || user.role == UserRole.admin;
  }
}
