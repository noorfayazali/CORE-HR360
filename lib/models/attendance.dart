enum AttendanceStatus { present, absent, halfDay, late, earlyOut }

class Attendance {
  final String id;
  final String employeeId;
  final DateTime date;
  final DateTime? clockInTime;
  final DateTime? clockOutTime;
  final AttendanceStatus status;
  final double totalHours;
  final double regularHours;
  final double overtimeHours;
  final String? clockInLocation;
  final String? clockOutLocation;
  final String? notes;
  final String? approvedBy;
  final DateTime? approvedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Attendance({
    required this.id,
    required this.employeeId,
    required this.date,
    this.clockInTime,
    this.clockOutTime,
    required this.status,
    this.totalHours = 0.0,
    this.regularHours = 0.0,
    this.overtimeHours = 0.0,
    this.clockInLocation,
    this.clockOutLocation,
    this.notes,
    this.approvedBy,
    this.approvedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isClockedIn => clockInTime != null && clockOutTime == null;
  
  bool get isClockedOut => clockInTime != null && clockOutTime != null;
  
  bool get isLate {
    if (clockInTime == null) return false;
    final standardStartTime = DateTime(
      clockInTime!.year,
      clockInTime!.month,
      clockInTime!.day,
      9, // 9 AM standard start time
      0,
    );
    return clockInTime!.isAfter(standardStartTime);
  }

  Duration? get workDuration {
    if (clockInTime == null || clockOutTime == null) return null;
    return clockOutTime!.difference(clockInTime!);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'employeeId': employeeId,
    'date': date.toIso8601String(),
    'clockInTime': clockInTime?.toIso8601String(),
    'clockOutTime': clockOutTime?.toIso8601String(),
    'status': status.name,
    'totalHours': totalHours,
    'regularHours': regularHours,
    'overtimeHours': overtimeHours,
    'clockInLocation': clockInLocation,
    'clockOutLocation': clockOutLocation,
    'notes': notes,
    'approvedBy': approvedBy,
    'approvedAt': approvedAt?.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Attendance.fromJson(Map<String, dynamic> json) => Attendance(
    id: json['id'],
    employeeId: json['employeeId'],
    date: DateTime.parse(json['date']),
    clockInTime: json['clockInTime'] != null ? DateTime.parse(json['clockInTime']) : null,
    clockOutTime: json['clockOutTime'] != null ? DateTime.parse(json['clockOutTime']) : null,
    status: AttendanceStatus.values.firstWhere((s) => s.name == json['status']),
    totalHours: json['totalHours']?.toDouble() ?? 0.0,
    regularHours: json['regularHours']?.toDouble() ?? 0.0,
    overtimeHours: json['overtimeHours']?.toDouble() ?? 0.0,
    clockInLocation: json['clockInLocation'],
    clockOutLocation: json['clockOutLocation'],
    notes: json['notes'],
    approvedBy: json['approvedBy'],
    approvedAt: json['approvedAt'] != null ? DateTime.parse(json['approvedAt']) : null,
    createdAt: DateTime.parse(json['createdAt']),
    updatedAt: DateTime.parse(json['updatedAt']),
  );

  Attendance copyWith({
    String? id,
    String? employeeId,
    DateTime? date,
    DateTime? clockInTime,
    DateTime? clockOutTime,
    AttendanceStatus? status,
    double? totalHours,
    double? regularHours,
    double? overtimeHours,
    String? clockInLocation,
    String? clockOutLocation,
    String? notes,
    String? approvedBy,
    DateTime? approvedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Attendance(
    id: id ?? this.id,
    employeeId: employeeId ?? this.employeeId,
    date: date ?? this.date,
    clockInTime: clockInTime ?? this.clockInTime,
    clockOutTime: clockOutTime ?? this.clockOutTime,
    status: status ?? this.status,
    totalHours: totalHours ?? this.totalHours,
    regularHours: regularHours ?? this.regularHours,
    overtimeHours: overtimeHours ?? this.overtimeHours,
    clockInLocation: clockInLocation ?? this.clockInLocation,
    clockOutLocation: clockOutLocation ?? this.clockOutLocation,
    notes: notes ?? this.notes,
    approvedBy: approvedBy ?? this.approvedBy,
    approvedAt: approvedAt ?? this.approvedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
