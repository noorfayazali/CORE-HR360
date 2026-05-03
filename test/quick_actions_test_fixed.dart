import 'package:flutter_test/flutter_test.dart';
import 'package:hr360/main.dart';
import 'package:flutter/material.dart';
import 'package:hr360/models/user.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/services/database_initialization_service.dart';
import 'package:provider/provider.dart';

void main() {
  group('Quick Actions Tests for All Roles', () {
    // Increase timeout for all tests to handle async operations
    final timeout = const Duration(seconds: 30);

    testWidgets('Admin quick actions test', (WidgetTester tester) async {
      // Create an auth service instance
      final authService = AuthService();

      // Mock the admin user directly in the service
      authService.setCurrentUserForTesting(User(
        id: 'admin-1',
        email: 'admin@example.com',
        firstName: 'Admin',
        lastName: 'User',
        role: UserRole.admin,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));

      // Build the app
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authService),
            Provider(create: (_) => DatabaseInitializationService()),
          ],
          child: MaterialApp(
            home: HR360App(
              databaseService: DatabaseInitializationService(),
              authService: authService,
            ),
          ),
        ),
      );

      // Navigate to dashboard with increased timeout
      await tester.pumpAndSettle(timeout);
      
      // Verify we're on the dashboard
      expect(find.byType(Scaffold), findsOneWidget);

      // Test Admin Quick Actions
      // 1. Add Employee Quick Action
      final addEmployeeButton = find.byKey(const Key('add_employee_quick_action'));
      expect(addEmployeeButton, findsOneWidget);
      await tester.tap(addEmployeeButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('Add Employee'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);

      // 2. Manage Users Quick Action
      final manageUsersButton = find.byKey(const Key('manage_users_quick_action'));
      expect(manageUsersButton, findsOneWidget);
      await tester.tap(manageUsersButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('Manage Users'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);

      // 3. System Settings Quick Action
      final systemSettingsButton = find.byKey(const Key('system_settings_quick_action'));
      expect(systemSettingsButton, findsOneWidget);
      await tester.tap(systemSettingsButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('System Settings'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);

      // 4. Reports Quick Action
      final reportsButton = find.byKey(const Key('reports_quick_action'));
      expect(reportsButton, findsOneWidget);
      await tester.tap(reportsButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('Reports'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);
    });

    testWidgets('HR quick actions test', (WidgetTester tester) async {
      // Create an auth service instance
      final authService = AuthService();

      // Mock the HR user directly in the service
      authService.setCurrentUserForTesting(User(
        id: 'hr-1',
        email: 'hr@example.com',
        firstName: 'HR',
        lastName: 'User',
        role: UserRole.hr,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));

      // Build the app
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authService),
            Provider(create: (_) => DatabaseInitializationService()),
          ],
          child: MaterialApp(
            home: HR360App(
              databaseService: DatabaseInitializationService(),
              authService: authService,
            ),
          ),
        ),
      );

      // Navigate to dashboard with increased timeout
      await tester.pumpAndSettle(timeout);

      // Test HR Quick Actions
      // 1. Leave Requests Quick Action
      final leaveRequestsButton = find.byKey(const Key('leave_requests_quick_action'));
      expect(leaveRequestsButton, findsOneWidget);
      await tester.tap(leaveRequestsButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('Leave Requests'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);

      // 2. Employee Management Quick Action
      final employeeManagementButton = find.byKey(const Key('employee_management_quick_action'));
      expect(employeeManagementButton, findsOneWidget);
      await tester.tap(employeeManagementButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('Employees'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);

      // 3. Payroll Quick Action
      final payrollButton = find.byKey(const Key('payroll_quick_action'));
      expect(payrollButton, findsOneWidget);
      await tester.tap(payrollButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('Payroll'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);

      // 4. Recruitment Quick Action
      final recruitmentButton = find.byKey(const Key('recruitment_quick_action'));
      expect(recruitmentButton, findsOneWidget);
      await tester.tap(recruitmentButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('Recruitment'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);
    });

    testWidgets('Manager quick actions test', (WidgetTester tester) async {
      // Create an auth service instance
      final authService = AuthService();

      // Mock the manager user directly in the service
      authService.setCurrentUserForTesting(User(
        id: 'manager-1',
        email: 'manager@example.com',
        firstName: 'Manager',
        lastName: 'User',
        role: UserRole.manager,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));

      // Build the app
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authService),
            Provider(create: (_) => DatabaseInitializationService()),
          ],
          child: MaterialApp(
            home: HR360App(
              databaseService: DatabaseInitializationService(),
              authService: authService,
            ),
          ),
        ),
      );

      // Navigate to dashboard with increased timeout
      await tester.pumpAndSettle(timeout);

      // Test Manager Quick Actions
      // 1. Team Attendance Quick Action
      final teamAttendanceButton = find.byKey(const Key('team_attendance_quick_action'));
      expect(teamAttendanceButton, findsOneWidget);
      await tester.tap(teamAttendanceButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('Team Attendance'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);

      // 2. Leave Approval Quick Action
      final leaveApprovalButton = find.byKey(const Key('leave_approval_quick_action'));
      expect(leaveApprovalButton, findsOneWidget);
      await tester.tap(leaveApprovalButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('Leave Approval'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);

      // 3. Performance Review Quick Action
      final performanceReviewButton = find.byKey(const Key('performance_review_quick_action'));
      expect(performanceReviewButton, findsOneWidget);
      await tester.tap(performanceReviewButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('Performance Review'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);
    });

    testWidgets('Employee quick actions test', (WidgetTester tester) async {
      // Create an auth service instance
      final authService = AuthService();

      // Mock the employee user directly in the service
      authService.setCurrentUserForTesting(User(
        id: 'employee-1',
        email: 'employee@example.com',
        firstName: 'Employee',
        lastName: 'User',
        role: UserRole.employee,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));

      // Build the app
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: authService,
          child: MaterialApp(
            home: HR360App(
              databaseService: DatabaseInitializationService(),
              authService: authService,
            ),
          ),
        ),
      );

      // Navigate to dashboard with increased timeout
      await tester.pumpAndSettle(timeout);

      // Test Employee Quick Actions
      // 1. Check In Quick Action
      final checkInButton = find.byKey(const Key('check_in_quick_action'));
      expect(checkInButton, findsOneWidget);
      await tester.tap(checkInButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('Check In'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);

      // 2. Apply Leave Quick Action
      final applyLeaveButton = find.byKey(const Key('apply_leave_quick_action'));
      expect(applyLeaveButton, findsOneWidget);
      await tester.tap(applyLeaveButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('Apply Leave'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);

      // 3. My Attendance Quick Action
      final myAttendanceButton = find.byKey(const Key('my_attendance_quick_action'));
      expect(myAttendanceButton, findsOneWidget);
      await tester.tap(myAttendanceButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('My Attendance'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);

      // 4. My Profile Quick Action
      final myProfileButton = find.byKey(const Key('my_profile_quick_action'));
      expect(myProfileButton, findsOneWidget);
      await tester.tap(myProfileButton);
      await tester.pumpAndSettle(timeout);
      expect(find.text('My Profile'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle(timeout);
    });
  });
}
