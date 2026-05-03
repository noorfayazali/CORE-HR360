# Flutter Analyze Fixes TODO

## Critical Errors (6)
- [x] Define AdvancedChartsSection class (used in 3 files: enhanced_dashboard_screen_final.dart, enhanced_dashboard_screen_fixed.dart, ai_analytics_widgets_fixed.dart)
- [ ] Fix undefined 'enabled' parameter in profile_screen.dart
- [ ] Fix undefined 'details' parameter in error_handler_service.dart (2 instances)
- [ ] Fix undefined 'details' parameter in network_service.dart
- [ ] Fix argument type mismatch in network_service.dart

## Warnings (9)
- [ ] Remove unused '_leavesService' field in leaves_screen.dart
- [ ] Remove unused '_buildLeaveCard' method in leaves_screen.dart
- [ ] Remove unused 'result' variable in payroll_screen.dart
- [ ] Remove unused import 'employee.dart' in profile_screen.dart
- [ ] Remove unused import 'dart:convert' in ai_powered_resume_service.dart
- [ ] Remove unused import 'http.dart' in ai_powered_resume_service.dart
- [ ] Remove unused import 'path.dart' in ai_powered_resume_service.dart
- [ ] Remove unused import 'path_provider.dart' in ai_powered_resume_service.dart
- [ ] Remove unused '_mockApiEndpoint' field in ai_powered_resume_service.dart
- [ ] Remove unused import 'dart:convert' in ai_resume_service.dart
- [ ] Remove unused import 'employee.dart' in security_service.dart
- [ ] Remove unused import 'intl.dart' in advanced_charts.dart

## Info Issues (26)
- [ ] Replace deprecated 'withOpacity' with 'withValues' in leaves_screen.dart (2 instances)
- [ ] Replace deprecated 'withOpacity' with 'withValues' in advanced_charts.dart (2 instances)
- [ ] Fix build context synchronously issues in leaves_screen.dart (6 instances)
- [ ] Fix build context synchronously issues in payroll_screen.dart (3 instances)
- [ ] Fix build context synchronously issues in wellness_program_screen.dart (2 instances)
- [ ] Make '_leaveEvents' final in leaves_screen.dart
- [ ] Fix unnecessary braces in string interpolation in ai_resume_service.dart
- [ ] Fix unnecessary braces in string interpolation in wellness_service.dart (2 instances)
- [ ] Remove unnecessary cast in profile_screen.dart
- [ ] Replace deprecated 'value' with 'initialValue' in profile_screen.dart

## Verification
- [ ] Run flutter analyze to confirm all issues are resolved
