# Flutter Web Fix for HR360

## Root Cause Analysis
1. **AuthWrapper Infinite Loading**: FutureBuilder in AuthWrapper calls `authService.checkAuthStatus()` which never resolves on web
2. **Database Initialization Conflict**: ServiceInitializer tries to initialize SQLite database on web, causing failures
3. **AuthService Web Handling**: AuthService has web-specific code but initialization flow is broken
4. **Storage Solution**: Need web-safe storage (Hive) instead of SQLite

## Planned Fixes
- [ ] Update ServiceInitializer to skip database init on web
- [ ] Fix AuthService web initialization
- [ ] Update AuthWrapper to handle web properly
- [ ] Implement Hive-based web storage
- [ ] Test routing after auth resolution

## Implementation Steps
1. Modify ServiceInitializer for web-specific initialization
2. Update AuthService to use Hive for web storage
3. Fix AuthWrapper FutureBuilder handling
4. Ensure proper navigation flow
