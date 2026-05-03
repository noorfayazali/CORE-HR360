# Flutter Compilation Fixes - Implementation Plan

## Steps to Fix Compilation Errors:
- [x] Fixed deprecated `withOpacity` usage in wellness_program_widget.dart (replaced with `withValues(alpha: value)`)
1. [x] Fix main.dart imports and initialization

## Current Issues Identified:

### main.dart:
- Missing import for sqflite_common_ffi
- Using broken auth_service.dart instead of auth_service_fixed.dart
- Missing request import for web platform detection

### auth_service.dart:
- Syntax error around line 219 (malformed JSON structure)
- Missing proper imports for platform detection
- Database factory usage issues

## Implementation Details:

### File: lib/main.dart
- Add missing import: `import 'package:sqflite_common_ffi/sqflite_ffi.dart';`
- Change auth service import to use fixed version
- Add proper initialization for FFI on desktop platforms

### File: lib/services/auth_service.dart
- Fix syntax error in signUp method (line 219)
- Ensure proper imports for platform detection
- Remove duplicate database initialization code

## Testing:
- Run `flutter clean && flutter pub get`
- Test compilation with `flutter build`
- Verify app runs without errors
