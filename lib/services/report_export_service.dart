import 'package:hr360/services/unified_database_service.dart';

class ReportExportService {
  
  // Simulate CSV Generation
  String generateCsv(List<String> headers, List<List<dynamic>> rows) {
    final buffer = StringBuffer();
    
    // Write Headers
    buffer.writeln(headers.join(','));
    
    // Write Rows
    for (final row in rows) {
      buffer.writeln(row.map((e) => _escapeCsv(e)).join(','));
    }
    
    return buffer.toString();
  }

  String _escapeCsv(dynamic value) {
    if (value == null) return '';
    String str = value.toString();
    if (str.contains(',') || str.contains('"') || str.contains('\n')) {
      str = str.replaceAll('"', '""');
      return '"$str"';
    }
    return str;
  }

  // Pre-defined Report Exports

  Future<String> exportEmployeeMasterCsv() async {
    final db = await UnifiedDatabaseService().database;
    final results = await db.query('employees');
    
    if (results.isEmpty) return '';

    final headers = results.first.keys.toList();
    final rows = results.map((e) => e.values.toList()).toList();
    
    return generateCsv(headers, rows);
  }

  Future<String> exportPayrollRegisterCsv(int month, int year) async {
    final db = await UnifiedDatabaseService().database;
    // Filter by dates
    final start = DateTime(year, month, 1).toIso8601String();
    final end = DateTime(year, month + 1, 0).toIso8601String();

    final results = await db.query(
      'payroll',
      where: 'paymentDate BETWEEN ? AND ?',
      whereArgs: [start, end]
    );

    if (results.isEmpty) return 'No Data';

    // Simplify columns for export
    final headers = ['Payroll ID', 'Employee ID', 'Net Pay', 'Deductions', 'Payment Date'];
    final rows = results.map((e) => [
      e['id'],
      e['employeeId'],
      e['netPay'],
      e['deductions'],
      e['paymentDate']
    ]).toList();

    return generateCsv(headers, rows);
  }
}
