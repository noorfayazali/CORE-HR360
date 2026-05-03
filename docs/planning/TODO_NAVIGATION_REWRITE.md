# Navigation Rewrite Plan

## Current Issues
- 30+ duplicate profile screen files causing confusion
- No centralized routing system - direct MaterialPageRoute pushes everywhere
- No named routes for deep linking
- No navigation guards for authentication/roles
- Navigation state not properly managed across app restarts
- Inconsistent navigation patterns across screens
- No navigation history stack

## Goals
- Create centralized routing with named routes
- Implement proper navigation guards
- Clean up duplicate screen files
- Add navigation service for consistent routing
- Support deep linking
- Add navigation history management
- Role-based navigation access

## Implementation Steps

### Phase 1: Core Infrastructure
1. Create `lib/services/navigation_service.dart` - Central navigation service
2. Create `lib/routes/app_routes.dart` - Named route definitions
3. Create `lib/routes/route_guards.dart` - Authentication and role guards
4. Create `lib/routes/route_generator.dart` - Route generation logic

### Phase 2: Screen Cleanup
1. Analyze all profile screen files and keep only the best implementation
2. Remove duplicate screen files across all directories
3. Standardize screen naming conventions

### Phase 3: Main App Updates
1. Update `lib/main.dart` to use named routes
2. Update `lib/screens/auth/auth_wrapper.dart` to use navigation service
3. Update `lib/screens/main/main_screen.dart` to use centralized routing

### Phase 4: Navigation Updates
1. Update all `Navigator.push` calls to use navigation service
2. Update drawer navigation in main screen
3. Update dashboard quick actions
4. Update all screen-to-screen navigation

### Phase 5: Advanced Features
1. Add deep linking support
2. Add navigation history stack
3. Add back navigation handling
4. Add navigation state persistence

## Files to Create
- `lib/services/navigation_service.dart`
- `lib/routes/app_routes.dart`
- `lib/routes/route_guards.dart`
- `lib/routes/route_generator.dart`

## Files to Update
- `lib/main.dart`
- `lib/screens/auth/auth_wrapper.dart`
- `lib/screens/main/main_screen.dart`
- All screen files with navigation calls
- Remove duplicate profile screens

## Files to Remove
- All duplicate profile screen files (keep only 1-2 best implementations)
- Any other duplicate screen files identified during analysis
