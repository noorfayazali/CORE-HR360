import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/services/notifications_service.dart';
import 'package:hr360/utils/logger.dart';

class LeaveApprovalService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();
  final NotificationsService _notificationsService = NotificationsService();

  Future<void> initialize() async {}
  
  Future<void> approveLeaveRequest(String leaveId, String approverId) async {
    try {
      final db = await _dbService.database;
      
      // 1. Get Leave to find employeeId
      final results = await db.query(
        'leaves',
        where: 'id = ?',
        whereArgs: [leaveId],
      );
      
      if (results.isEmpty) throw Exception('Leave not found');
      final leave = results.first;
      final employeeId = leave['employeeId'] as String;

      // 2. Update Status
      await db.update(
        'leaves',
        {
          'status': 'Approved', 
          'approvedBy': approverId,
          'approvedAt': DateTime.now().toIso8601String(),
          'updatedAt': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [leaveId],
      );

      // 3. Send Notification
      await _sendLeaveStatusNotification(employeeId, true);
      
    } catch (e) {
      Logger.error('Error approving leave', e);
      throw e;
    }
  }

  Future<void> rejectLeaveRequest(String leaveId, String approverId, String reason) async {
    try {
      final db = await _dbService.database;

       // 1. Get Leave
      final results = await db.query(
        'leaves',
        where: 'id = ?',
        whereArgs: [leaveId],
      );
      if (results.isEmpty) throw Exception('Leave not found');
      final leave = results.first;
      final employeeId = leave['employeeId'] as String;

      // 2. Update Status
      await db.update(
        'leaves',
        {
          'status': 'Rejected',
          'approvedBy': approverId, 
          'rejectionReason': reason,
          'approvedAt': DateTime.now().toIso8601String(), 
          'updatedAt': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [leaveId],
      );

       // 3. Send Notification
      await _sendLeaveStatusNotification(employeeId, false);

    } catch (e) {
      Logger.error('Error rejecting leave', e);
      throw e;
    }
  }

  Future<void> _sendLeaveStatusNotification(String userId, bool isApproved) async {
    try {
      if (isApproved) {
        await _notificationsService.createNotification(
          employeeId: userId, // Fixed: userId -> employeeId
          title: 'Leave Approved',
          message: 'Your leave request has been approved.',
          type: 'leave_approved',
        );
      } else {
        await _notificationsService.createNotification(
          employeeId: userId, // Fixed: userId -> employeeId
          title: 'Leave Rejected',
          message: 'Your leave request has been rejected.',
          type: 'leave_rejected',
        );
      }
    } catch (e) {
      Logger.warning('Failed to send notification for leave status: $e'); // Fixed: warn -> warning
    }
  }
}
