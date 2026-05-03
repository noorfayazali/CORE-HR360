import 'package:hr360/services/unified_database_service.dart';

import 'package:uuid/uuid.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;


class AttendanceService {
  final UnifiedDatabaseService _dbService = UnifiedDatabaseService();
  final Uuid _uuid = const Uuid();

  // No initializer needed for SQLite as it lazily inits
  Future<void> initialize() async {}

  Future<void> checkIn({
    required String employeeId,
    required String organizationId,
    required DateTime date,
    required DateTime checkInTime,
    double? latitude,
    double? longitude,
  }) async {
    // Basic check-in implementation
    await checkInWithLocation(
      employeeId: employeeId,
      organizationId: organizationId,
      date: date,
      checkInTime: checkInTime,
      latitude: latitude,
      longitude: longitude,
    );
  }

  Future<Map<String, dynamic>?> _getShift(String employeeId, DateTime date) async {
    if (kIsWeb) return null;
    final db = await _dbService.database;
    // Find active assignment
    final dateStr = date.toIso8601String().split('T')[0];
    final assignments = await db.rawQuery('''
      SELECT s.* FROM work_shifts s
      JOIN shift_assignments sa ON s.id = sa.shiftId
      WHERE sa.employeeId = ? AND sa.startDate <= ? AND (sa.endDate >= ? OR sa.endDate IS NULL)
    ''', [employeeId, dateStr, dateStr]);

    if (assignments.isNotEmpty) {
      return assignments.first;
    }
    return null; // Default or General shift
  }

  Future<void> checkInWithLocation({
    required String employeeId,
    required String organizationId,
    required DateTime date,
    required DateTime checkInTime,
    double? latitude,
    double? longitude,
  }) async {
    final attendanceId = _uuid.v4();
    final now = DateTime.now().toIso8601String();
    
    // Shift Validation
    final shift = await _getShift(employeeId, date);
    String status = 'Present';
    
    if (shift != null) {
      // Parse shift start time (e.g., "09:00")
      final startTimeParts = (shift['startTime'] as String).split(':');
      final shiftStart = DateTime(
        date.year, date.month, date.day, 
        int.parse(startTimeParts[0]), int.parse(startTimeParts[1])
      );
      
      // 15 mins grace period
      if (checkInTime.isAfter(shiftStart.add(const Duration(minutes: 15)))) {
        status = 'Late';
      }
    }

    final attendanceData = {
      'id': attendanceId,
      'employeeId': employeeId,
      'organizationId': organizationId,
      'organization_id': organizationId,
      'date': date.toIso8601String(),
      'checkInTime': checkInTime.toIso8601String(),
      'checkOutTime': null,
      'status': status,
      'latitude': latitude,
      'longitude': longitude,
      'locationVerified': (latitude != null && longitude != null) ? 1 : 0,
      'createdAt': now,
      'updatedAt': now,
    };

    try {
      if (!kIsWeb) {
        final db = await _dbService.database;
        await db.insert('attendance', attendanceData);
      }
      
      // Send Notification (Using new service)
      // await NotificationService().sendNotification(
      //   recipientId: employeeId,
      //   title: 'Clocked In',
      //   message: 'You have successfully clocked in at $checkInTime',
      //   type: 'Info'
      // );
    } catch (e) {
      debugPrint('Error during check-in: $e');
      throw e;
    }
  }


  Future<void> checkOut({
    required String attendanceId,
    required DateTime checkOutTime,
  }) async {
    if (kIsWeb) return;
    try {
      final db = await _dbService.database;
      await db.update(
        'attendance',
        {'checkOutTime': checkOutTime.toIso8601String(), 'status': 'Present'}, // Update status to confirm present
        where: 'id = ?',
        whereArgs: [attendanceId],
      );
    } catch (e) {
      debugPrint('Error during check-out: $e');
      throw e;
    }
  }


  Future<Map<String, dynamic>> generateAttendanceReport({
    required String employeeId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (kIsWeb) {
      return {
        'employeeId': employeeId,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'totalDays': 0, 'presentDays': 0, 'lateDays': 0, 'absentDays': 0,
        'attendancePercentage': 0.0, 'totalHours': 0.0, 'overtimeHours': 0.0, 'averageHoursPerDay': 0.0,
      };
    }
    final attendanceRecords = await _dbService.getAttendanceByEmployee(employeeId);
    // ... filtering ...
    final filteredRecords = attendanceRecords.where((record) {
      final recordDate = DateTime.parse(record['date']);
      return recordDate.isAfter(startDate.subtract(const Duration(days: 1))) &&
             recordDate.isBefore(endDate.add(const Duration(days: 1)));
    }).toList();

    int presentDays = 0;
    int absentDays = 0;
    int lateDays = 0;
    double totalHours = 0;
    double overtimeHours = 0;

    for (final record in filteredRecords) {
      if (record['status'] == 'Present' || record['status'] == 'Late') {
        presentDays++;
        if (record['status'] == 'Late') lateDays++;
        
        if (record['checkInTime'] != null && record['checkOutTime'] != null) {
          final checkIn = DateTime.parse(record['checkInTime']);
          final checkOut = DateTime.parse(record['checkOutTime']);
          final hours = checkOut.difference(checkIn).inMinutes / 60.0;
          totalHours += hours;
          
          // Get shift duration for this specific day
          final shift = await _getShift(employeeId, DateTime.parse(record['date']));
          double shiftDuration = 9.0; // Default 9 hours (including break)
          if (shift != null) {
             final startParts = (shift['startTime'] as String).split(':');
             final endParts = (shift['endTime'] as String).split(':');
             // Simplified calculation assuming same day
             final start = int.parse(startParts[0]) * 60 + int.parse(startParts[1]);
             final end = int.parse(endParts[0]) * 60 + int.parse(endParts[1]);
             shiftDuration = (end - start) / 60.0;
          }

          if (hours > shiftDuration) {
            overtimeHours += (hours - shiftDuration);
          }
        }
      } else {
        absentDays++;
      }
    }

    final totalDays = presentDays + absentDays; // Simplified total
    final attendancePercentage = totalDays > 0 ? (presentDays / totalDays) * 100 : 0.0;
    final averageHoursPerDay = presentDays > 0 ? totalHours / presentDays : 0.0;

    return {
      'employeeId': employeeId,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'totalDays': totalDays,
      'presentDays': presentDays,
      'lateDays': lateDays,
      'absentDays': absentDays,
      'attendancePercentage': attendancePercentage,
      'totalHours': totalHours,
      'overtimeHours': overtimeHours,
      'averageHoursPerDay': averageHoursPerDay,
    };
  }

  Future<Map<String, dynamic>> generateMonthlyReport({
    required String employeeId,
    required int year,
    required int month,
  }) async {
    final startDate = DateTime(year, month, 1);
    final endDate = DateTime(year, month + 1, 0);

    return await generateAttendanceReport(
      employeeId: employeeId,
      startDate: startDate,
      endDate: endDate,
    );

  }

  // --- Helper Methods & Wrappers ---

  Future<List<Map<String, dynamic>>> getAttendanceByEmployee(String employeeId) async {
    if (kIsWeb) return [];
    return await _dbService.getAttendanceByEmployee(employeeId);
  }
  
  Future<List<Map<String, dynamic>>> getTodayAttendance(String organizationId) async {
    if (kIsWeb) return [];
    final db = await _dbService.database;
    final today = DateTime.now().toIso8601String().split('T')[0];
    
    final records = await db.rawQuery('''
      SELECT a.*, e.firstName, e.lastName, e.department, e.designation, e.profilePicture 
      FROM attendance a
      JOIN employees e ON a.employeeId = e.id
      WHERE e.organizationId = ? AND a.date LIKE ?
      ORDER BY a.checkInTime DESC
    ''', [organizationId, '$today%']);
    
    return records;
  }

  Future<List<Map<String, dynamic>>> getOrganizationAttendanceHistory(String organizationId) async {
    if (kIsWeb) return [];
    final db = await _dbService.database;
    
    final records = await db.rawQuery('''
      SELECT a.*, e.firstName, e.lastName, e.department, e.designation 
      FROM attendance a
      JOIN employees e ON a.employeeId = e.id
      WHERE e.organizationId = ?
      ORDER BY a.checkInTime DESC
    ''', [organizationId]);
    
    return records;
  }
  
  Future<Position?> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Test if location services are enabled.
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return null;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return null;
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      return null;
    } 

    return await Geolocator.getCurrentPosition();
  }
}
