# HR360 Dual Database Architecture Implementation Plan

## Overview
Implement dual-database architecture with SQLite (offline) and Firebase/Supabase (online) with seamless synchronization.

## Tasks

### Phase 1: Core Architecture Setup
- [x] Update pubspec.yaml with cloud dependencies (firebase_core, cloud_firestore, supabase_flutter)
- [x] Create lib/config/cloud_config.dart for provider selection
- [x] Create lib/services/cloud_database_service.dart (abstract interface)
- [x] Create lib/services/firebase_service.dart (Firebase implementation)
- [x] Create lib/services/supabase_service.dart (Supabase implementation)

### Phase 2: Repository Pattern Implementation
- [x] Create lib/repositories/base_repository.dart (abstract base class)
- [x] Create lib/repositories/employee_repository.dart
- [ ] Create lib/repositories/attendance_repository.dart
- [ ] Create lib/repositories/leave_repository.dart
- [ ] Create lib/repositories/payroll_repository.dart

### Phase 3: Synchronization Manager
- [x] Create lib/services/sync_manager.dart
- [ ] Implement conflict resolution (timestamp-based last-write-wins)
- [ ] Add network detection and sync triggers
- [ ] Implement background sync without user interruption

### Phase 4: Service Layer Updates
- [ ] Update lib/services/employee_service.dart to use repository pattern
- [ ] Update lib/services/attendance_service.dart to use repository pattern
- [ ] Update lib/services/enhanced_leaves_service.dart to use repository pattern
- [ ] Update lib/services/payroll_service.dart to use repository pattern

### Phase 5: Role-Based Access Control
- [ ] Implement role-based data access (Admin, HR, Manager, Employee)
- [ ] Add data filtering based on user roles
- [ ] Ensure sensitive data not cached offline

### Phase 6: Chatbot Integration
- [ ] Update lib/services/ai_chatbot_service_enhanced.dart for offline/online modes
- [ ] Implement FAQ caching for offline use
- [ ] Add live HR responses for online mode

### Phase 7: Security & Encryption
- [ ] Implement SQLite database encryption
- [ ] Add secure cloud database rules
- [ ] Implement data encryption during sync

### Phase 8: Testing & Validation
- [ ] Test offline functionality
- [ ] Test synchronization scenarios
- [ ] Test conflict resolution
- [ ] Validate role-based access

## Architecture Components

### Database Schema (SQLite + Cloud)
- Users: Authentication and roles
- Employees: Core employee data (cached offline)
- Attendance: Time tracking (cached offline)
- Leaves: Leave requests (cached offline)
- Payroll: Salary data (online only - sensitive)
- Documents: File metadata (online only)
- Chatbot: Conversations (cached offline)

### Sync Flow
1. Detect network availability
2. Queue offline changes
3. Sync to cloud when online
4. Resolve conflicts using timestamps
5. Update local cache

### Technology Stack
- Local: SQLite with encryption
- Cloud: Firebase Firestore or Supabase
- Sync: Custom SyncManager with conflict resolution
- Security: Encrypted sync, role-based access
