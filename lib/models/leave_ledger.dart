class LeaveLedgerEntry {
  final String id;
  final String employeeId;
  final String leaveType;
  final String transactionType; // ACCRUAL, DEBIT, LWP, CREDIT, EXPIRE, CARRY_FORWARD
  final double days;
  final double balanceAfter;
  final String policyVersion;
  final DateTime timestamp;
  final String? approvedBy;

  LeaveLedgerEntry({
    required this.id,
    required this.employeeId,
    required this.leaveType,
    required this.transactionType,
    required this.days,
    required this.balanceAfter,
    required this.policyVersion,
    required this.timestamp,
    this.approvedBy,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employeeId': employeeId,
      'leaveType': leaveType,
      'transactionType': transactionType,
      'days': days,
      'balanceAfter': balanceAfter,
      'policyVersion': policyVersion,
      'timestamp': timestamp.toIso8601String(),
      'approvedBy': approvedBy,
    };
  }

  factory LeaveLedgerEntry.fromJson(Map<String, dynamic> json) {
    return LeaveLedgerEntry(
      id: json['id'],
      employeeId: json['employeeId'],
      leaveType: json['leaveType'],
      transactionType: json['transactionType'],
      days: (json['days'] as num).toDouble(),
      balanceAfter: (json['balanceAfter'] as num).toDouble(),
      policyVersion: json['policyVersion'] ?? '1.0',
      timestamp: DateTime.parse(json['timestamp']),
      approvedBy: json['approvedBy'],
    );
  }
}
