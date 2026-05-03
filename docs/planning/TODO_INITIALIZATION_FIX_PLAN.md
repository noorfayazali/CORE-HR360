# HR360 Service Initialization Fix Plan

## Current Issues
1. ServiceInitializer calls initialize() on services that don't have this method
2. AuthService initializes database independently, causing conflicts
3. Improper initialization order - database should be first
4. Some services initialized with database, others without
5. No proper error handling for services without initialize methods

## Analysis of Services

### Services with initialize() method:
- AuthService (needs database)
- SecurityService (no database dependency)
- NetworkService (no database dependency)
- ReportsService (needs database readiness)

### Services without initialize() method:
- AttendanceService
- PayrollService
- LeavesService
- EmployeeService
- PerformanceService
- NotificationsService
- AIChatbotService

### Services that need database:
- AuthService
- ReportsService
- All business services (Attendance, Payroll, etc.) - but they don't have initialize()

## Fix Plan

### 1. Update ServiceInitializer
- Only call initialize() on services that have it
- Initialize database first
- Initialize core services (Auth, Security, Network) with proper dependencies
- Initialize business services without calling initialize() since they don't have it

### 2. Fix AuthService
- Remove independent database initialization
- Rely on ServiceInitializer for database setup

### 3. Ensure proper order:
1. Database initialization
2. Core services (Security, Network)
3. AuthService (depends on database)
4. Business services (Reports, etc.)

### 4. Add error handling
- Catch exceptions for services without initialize()
- Log warnings instead of failing
- Continue initialization for other services

## Implementation Steps
1. Update ServiceInitializer to check for initialize method existence
2. Remove database init from AuthService
3. Test initialization flow
4. Verify all services work after initialization
