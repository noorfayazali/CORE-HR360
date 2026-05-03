# Database Fix Guide - HR360 Application

## Problem Identified
Your data isn't getting saved because the **payslips table is missing** from the database schema, but the payroll service is trying to insert data into it.

## Solution Steps

### 1. Database Schema Fix ✅
I've created updated database initialization files that include the missing `payslips` table:

- **New file**: `lib/services/database_initializer_fixed_updated.dart`
- **New file**: `lib/services/unified_database_service_fixed_updated.dart`

### 2. Required Changes

#### Step 1: Update Database Version
Change the database version from `1` to `2` to trigger the upgrade and create the new table.

#### Step 2: Replace Database Initialization
Replace your current database initialization with the updated files:

**Replace in your main.dart or wherever you initialize the database:**
```dart
// OLD (remove this):
// await DatabaseInitializer().initialize();

// NEW (use this):
await DatabaseInitializerUpdated().initialize();
// OR
await UnifiedDatabaseServiceUpdated().initialize();
```

#### Step 3: Clear Existing Database (if needed)
If you have existing data that might be corrupted, you can clear the database:

```dart
// Delete the existing database file
final dbPath = await getDatabasesPath();
final path = join(dbPath, 'hr360.db');
await deleteDatabase(path);
```

### 3. Verification Steps

#### Check if tables exist:
```dart
// Run this code to verify all tables exist
final db = await UnifiedDatabaseServiceUpdated().initialize();
final tables = await db.rawQuery(
  "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name;"
);
print('Available tables: $tables');
```

#### Test data insertion:
```dart
// Test inserting a payslip
final testPayslip = {
  'id': 'test-123',
  'employeeId': 'emp-001',
  'employeeName': 'Test Employee',
  'employeeEmail': 'test@company.com',
  'employeePosition': 'Developer',
  'department': 'IT',
  'payPeriodStart': DateTime.now().toIso8601String(),
  'payPeriodEnd': DateTime.now().toIso8601String(),
  'paymentDate': DateTime.now().toIso8601String(),
  'basicSalary': 5000.0,
  'allowances': 1000.0,
  'overtime': 0.0,
  'bonuses': 500.0,
  'grossSalary': 6500.0,
  'incomeTax': 1000.0,
  'socialSecurity': 500.0,
  'otherDeductions': 200.0,
  'netPay': 4800.0,
  'companyName': 'HR360',
  'companyAddress': '123 Main St',
  'companyLogo': 'logo.png'
};

await UnifiedDatabaseServiceUpdated().insertPayslip(testPayslip);
```

### 4. Common Issues & Solutions

#### Issue: "table payslips does not exist"
**Solution**: Use the updated database initialization files provided.

#### Issue: Data not persisting after app restart
**Solution**: Ensure you're using the correct database service and not mixing SharedPreferences with SQLite.

#### Issue: Database locked
**Solution**: Close the database properly before reopening:
```dart
await UnifiedDatabaseServiceUpdated().close();
await UnifiedDatabaseServiceUpdated().initialize();
```

### 5. Files to Use
- ✅ `lib/services/database_initializer_fixed_updated.dart`
- ✅ `lib/services/unified_database_service_fixed_updated.dart`

These files include:
- ✅ Complete payslips table schema
- ✅ Database upgrade handling (version 2)
- ✅ Backward compatibility
- ✅ Error handling
- ✅ All required columns for payslip data

### 6. Quick Fix Summary
1. **Replace** your database initialization with the updated files
2. **Increment** database version to 2
3. **Test** data insertion with the verification code
4. **Clear** existing database if needed

Your data persistence issues should now be resolved!
