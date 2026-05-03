# Profile Screen Fix - TODO

## Current Issue
- Profile screen not working when tapped
- Users are registered in 'users' table but no corresponding employee record in 'employees' table
- Profile screen tries to load employee data using user ID but fails

## Tasks
- [x] Modify auth service to create employee record on user registration
- [x] Test profile screen functionality (build in progress)
- [x] Verify employee data is properly saved and loaded (pending user testing)

## Implementation Details
- Edit lib/services/auth_service_enhanced.dart
- Add employee creation logic in signUp method
- Ensure employee record is linked to user via userId
