# Comprehensive Flutter Analysis Fixes TODO

## Critical Errors (Must Fix First)
### JSON Serialization Issues
- [x] lib/models/analytics.dart: Fix uri_has_not_been_generated for analytics.g.dart
- [x] lib/models/analytics.dart: Add missing _$KPIFromJson, _$KPIToJson methods
- [x] lib/models/analytics.dart: Add missing _$ChartDataFromJson, _$ChartDataToJson methods
- [x] lib/models/analytics.dart: Add missing _$AnalyticsDataFromJson, _$AnalyticsDataToJson methods
- [x] Regenerate all .g.dart files using build_runner

### Attendance Screen Issues
- [x] lib/screens/attendance/attendance_screen.dart: Implement missing _loadAllData method
- [x] lib/screens/attendance/attendance_screen.dart: Implement getCurrentLocation in AttendanceService
- [x] lib/screens/attendance/attendance_screen.dart: Implement checkInWithLocation in AttendanceService
- [x] lib/screens/attendance/attendance_screen.dart: Remove unused _loadAttendanceStatus method (Note: method is used in _loadAllData)

### Dashboard Issues
- [x] lib/screens/dashboard/enhanced_dashboard_screen.dart: Remove unused analytics_service import
- [x] lib/screens/dashboard/enhanced_dashboard_screen.dart: Fix undefined AnalyticsService method
- [x] lib/screens/dashboard/enhanced_dashboard_screen_final.dart: Fix AdvancedChartsSection not being a class
- [x] lib/screens/dashboard/enhanced_dashboard_screen_fixed.dart: Fix AdvancedChartsSection not being a class

### Profile Screen Issues
- [x] lib/screens/profile/profile_screen.dart: Remove unused employee.dart import
- [x] lib/screens/profile/profile_screen.dart: Remove unnecessary cast
- [x] lib/screens/profile/profile_screen.dart: Replace deprecated 'value' with 'initialValue'
- [x] lib/screens/profile/profile_screen.dart: Fix undefined 'enabled' named parameter

### Recruitment Issues
- [x] lib/screens/recruitment/recruitment_dashboard.dart: Define missing AIResumeService class

### Service Issues
- [x] lib/services/error_handler_service.dart: Implement logSecurityEvent in SecurityService
- [x] lib/services/network_service.dart: Implement getSecureData, getDeviceInfo, storeSecureData, generateSecureToken, sanitizeInput in SecurityService
- [x] lib/services/reports_service.dart: Fix missing required arguments (activeProjects, chartData, recentActivities, totalEmployees)
- [x] lib/services/security_service.dart: Remove unused employee.dart import
- [x] lib/services/service_initializer.dart: Implement initialize and reset methods in SecurityService
- [x] lib/services/validation_service.dart: Implement sanitizeInput, isValidPhoneNumber in SecurityService

### Widget Issues
- [x] lib/widgets/dashboard/ai_analytics_widgets_fixed.dart: Fix AdvancedChartsSection not being a class

## Warnings and Info (Lower Priority)
### Unused Imports
- [ ] lib/services/ai_powered_resume_service.dart: Remove unused imports (dart:convert, http, path, path_provider)
- [ ] lib/services/ai_resume_service.dart: Remove unused dart:convert import
- [ ] lib/widgets/dashboard/advanced_charts.dart: Remove unused intl import

### Unused Elements
- [ ] lib/screens/attendance/attendance_screen.dart: Remove unused _loadAttendanceStatus
- [ ] lib/screens/leaves/leaves_screen.dart: Remove unused _leavesService field and _buildLeaveCard method
- [ ] lib/screens/payroll/payroll_screen.dart: Remove unused 'result' variable
- [ ] lib/services/ai_powered_resume_service.dart: Remove unused _mockApiEndpoint field

### Deprecated Members
- [ ] lib/screens/leaves/leaves_screen.dart: Replace withOpacity with withValues (2 instances)
- [ ] lib/screens/payroll/payroll_screen.dart: Replace deprecated BuildContext usage (3 instances)
- [ ] lib/screens/wellness/wellness_program_screen.dart: Replace deprecated BuildContext usage (2 instances)
- [ ] lib/widgets/dashboard/advanced_charts.dart: Replace withOpacity with withValues (2 instances)

### Code Quality
- [ ] lib/screens/attendance/attendance_screen.dart: Make _attendanceHistory and _isLoading final
- [ ] lib/screens/leaves/leaves_screen.dart: Make _leaveEvents final
- [ ] lib/services/ai_resume_service.dart: Remove unnecessary braces in string interpolation
- [ ] lib/services/wellness_service.dart: Remove unnecessary braces in string interpolation (2 instances)

## Implementation Steps
1. [ ] Fix all critical JSON serialization issues first
2. [ ] Implement missing methods in services
3. [ ] Fix undefined classes and methods
4. [ ] Address deprecated member usage
5. [ ] Clean up unused imports and elements
6. [ ] Run flutter analyze to verify all fixes
7. [ ] Test application functionality
