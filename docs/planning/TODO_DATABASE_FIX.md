# Database and Null Safety Fix Implementation

## Issues to Fix
- [ ] Infinite loading on app re-run (without flutter clean)
- [ ] "type 'Null' is not a subtype of type 'Employee'" errors
- [ ] "type 'Null' is not a subtype of type 'String'" errors
- [ ] "no such table: leave_balances" SQLite error
- [ ] Tables added after initial DB creation not being created
- [ ] onCreate() not triggered again
- [ ] No DB migration/versioning working properly
- [ ] Unsafe null casting in models

## Implementation Plan

### 1. Fix Database Service (unified_database_service.dart)
- [ ] Improve onUpgrade logic to safely create missing tables
- [ ] Add table existence checks before creating
- [ ] Ensure leave_balances table is created properly
- [ ] Add defensive table creation for all tables

### 2. Fix Employee Model (employee.dart)
- [ ] Add null-safe fromJson parsing with defaults
- [ ] Handle null values for required fields
- [ ] Add fallback values for critical fields

### 3. Fix Profile Service (profile_service.dart)
- [ ] Add defensive null handling in queries
- [ ] Handle empty results gracefully
- [ ] Add error handling for database operations

### 4. Fix Profile Provider (profile_provider.dart)
- [ ] Add proper error states
- [ ] Handle loading states correctly
- [ ] Prevent infinite loading on data absence

### 5. Test and Verify
- [ ] Test database migration
- [ ] Test null handling
- [ ] Test app startup without flutter clean
- [ ] Verify all tables exist
- [ ] Check UI shows "No data found" instead of infinite loading

## Progress Tracking
- Started: [Current Date]
- Database fixes: In progress
- Model fixes: Not started
- Service fixes: Not started
- Provider fixes: Not started
- Testing: Not started
