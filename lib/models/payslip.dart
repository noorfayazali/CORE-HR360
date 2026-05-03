class Payslip {
  final String id;
  final String employeeId;
  final String employeeName;
  final String employeeEmail;
  final String employeePosition;
  final String department;
  final DateTime payPeriodStart;
  final DateTime payPeriodEnd;
  final DateTime paymentDate;
  final double basicSalary;
  final double allowances;
  final double overtime;
  final double bonuses;
  final double grossSalary;
  final double incomeTax;
  final double socialSecurity;
  final double otherDeductions;
  final double netPay;
  final String companyName;
  final String companyAddress;
  final String companyLogo;
  final String status;

  Payslip({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.employeeEmail,
    required this.employeePosition,
    required this.department,
    required this.payPeriodStart,
    required this.payPeriodEnd,
    required this.paymentDate,
    required this.basicSalary,
    required this.allowances,
    required this.overtime,
    required this.bonuses,
    required this.grossSalary,
    required this.incomeTax,
    required this.socialSecurity,
    required this.otherDeductions,
    required this.netPay,
    required this.companyName,
    required this.companyAddress,
    required this.companyLogo,
    this.status = 'Paid',
  });

  factory Payslip.fromJson(Map<String, dynamic> json) {
    return Payslip(
      id: json['id'],
      employeeId: json['employeeId'],
      employeeName: json['employeeName'],
      employeeEmail: json['employeeEmail'],
      employeePosition: json['employeePosition'],
      department: json['department'],
      payPeriodStart: DateTime.parse(json['payPeriodStart']),
      payPeriodEnd: DateTime.parse(json['payPeriodEnd']),
      paymentDate: DateTime.parse(json['paymentDate']),
      basicSalary: json['basicSalary'].toDouble(),
      allowances: json['allowances'].toDouble(),
      overtime: json['overtime'].toDouble(),
      bonuses: json['bonuses'].toDouble(),
      grossSalary: json['grossSalary'].toDouble(),
      incomeTax: json['incomeTax'].toDouble(),
      socialSecurity: json['socialSecurity'].toDouble(),
      otherDeductions: json['otherDeductions'].toDouble(),
      netPay: json['netPay'].toDouble(),
      companyName: json['companyName'],
      companyAddress: json['companyAddress'],
      companyLogo: json['companyLogo'],
      status: json['status'] ?? 'Paid',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employeeId': employeeId,
      'employeeName': employeeName,
      'employeeEmail': employeeEmail,
      'employeePosition': employeePosition,
      'department': department,
      'payPeriodStart': payPeriodStart.toIso8601String(),
      'payPeriodEnd': payPeriodEnd.toIso8601String(),
      'paymentDate': paymentDate.toIso8601String(),
      'basicSalary': basicSalary,
      'allowances': allowances,
      'overtime': overtime,
      'bonuses': bonuses,
      'grossSalary': grossSalary,
      'incomeTax': incomeTax,
      'socialSecurity': socialSecurity,
      'otherDeductions': otherDeductions,
      'netPay': netPay,
      'companyName': companyName,
      'companyAddress': companyAddress,
      'companyLogo': companyLogo,
      'status': status,
    };
  }
}
