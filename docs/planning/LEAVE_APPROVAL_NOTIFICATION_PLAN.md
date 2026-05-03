# Leave Approval Notification System Implementation Plan

## 🎯 **Objective**
Implement a comprehensive leave approval system where:
- Employees can apply for leave
- HR Managers and Team Managers (if employee is in a team) receive notifications
- Managers can approve/reject leave requests
- Employees receive notifications when leave is approved/rejected

## 📋 **Implementation Phases**

### **Phase 1: Enhanced Employee-Manager Relationships**
- [ ] Create TeamManagementService for hierarchical relationships
- [ ] Update EmployeeService with team management methods
- [ ] Add methods to get leave approvers (HR + manager)

### **Phase 2: Enhanced Leave Approval Workflow**
- [ ] Create LeaveApprovalService for approval/rejection logic
- [ ] Update EnhancedLeavesService with notification integration
- [ ] Add automatic notification sending on leave application

### **Phase 3: Enhanced Notification System**
- [ ] Update NotificationsService with targeted notifications
- [ ] Add notification types for leave workflow
- [ ] Add notification persistence and history

### **Phase 4: UI Updates**
- [ ] Update Leave Screen with real approval functionality
- [ ] Add notification center widget
- [ ] Enhance Team Leaves tab with actual data

### **Phase 5: Integration & Testing**
- [ ] Update ServiceInitializer with new services
- [ ] Add route guards for approval permissions
- [ ] Comprehensive testing of notification flow

## 🔧 **Technical Details**

### **Notification Flow:**
1. Employee applies for leave → Notify HR + Manager
2. Manager/HR approves/rejects → Notify employee
3. Status updates → Real-time UI updates

### **Approval Hierarchy:**
- Employee → Direct Manager (if exists) + HR Managers
- Manager → HR Managers only
- HR/Admin → Auto-approved

## 📁 **Files to Create/Modify**

### **New Files:**
- `lib/services/team_management_service.dart`
- `lib/services/leave_approval_service.dart`
- `lib/widgets/notification_center_widget.dart`

### **Modified Files:**
- `lib/services/enhanced_leaves_service.dart`
- `lib/services/notifications_service.dart`
- `lib/services/employee_service.dart`
- `lib/screens/leaves/leaves_screen_fixed.dart`
- `lib/services/service_initializer.dart`

## ✅ **Current Status**
- [x] Plan created and approved
- [ ] Phase 1: Starting implementation
