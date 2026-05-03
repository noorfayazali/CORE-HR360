
enum UserRole { admin, hr, manager, employee }

enum Permission {
  // Employee Management
  viewEmployees,
  editEmployees,
  deleteEmployees,
  
  // Payroll
  viewPayroll,
  processPayroll,
  viewOwnPayslip,
  
  // Leave & Attendance
  viewAllLeaves,
  approveLeaves,
  applyLeave,
  
  // System
  configureSystem,
  viewAuditLogs,
  manageUsers,
  
  // Reports
  viewAnalytics,
  exportReports,
}

class PermissionService {
  // Role-Permission Matrix
  static final Map<UserRole, Set<Permission>> _rolePermissions = {
    UserRole.admin: Permission.values.toSet(),
    
    UserRole.hr: {
      Permission.viewEmployees,
      Permission.editEmployees,
      Permission.viewPayroll,
      Permission.processPayroll,
      Permission.viewAllLeaves,
      Permission.approveLeaves,
      Permission.viewAnalytics,
      Permission.exportReports,
      Permission.viewOwnPayslip,
      Permission.applyLeave,
    },
    
    UserRole.manager: {
      Permission.viewEmployees, // Limited to team usually (needs logic)
      Permission.viewAllLeaves, // Team
      Permission.approveLeaves,
      Permission.viewOwnPayslip,
      Permission.applyLeave,
    },
    
    UserRole.employee: {
      Permission.viewOwnPayslip,
      Permission.applyLeave,
    },
  };

  bool hasPermission(String roleString, Permission permission) {
    // Parse role string to enum
    UserRole? role;
    try {
      role = UserRole.values.firstWhere((e) => e.name == roleString.toLowerCase());
    } catch (_) {
      return false; // Invalid role
    }

    return _rolePermissions[role]?.contains(permission) ?? false;
  }

  /// Check if user can access a specific employee's data
  bool canAccessEmployeeData(String currentUserId, String currentUserRole, String targetEmployeeId) {
    if (currentUserId == targetEmployeeId) return true; // Self access
    if (hasPermission(currentUserRole, Permission.editEmployees)) return true; // HR/Admin
    
    // TODO: Add Manager logic check (if target.managerId == currentUserId)
    return false;
  }
}
