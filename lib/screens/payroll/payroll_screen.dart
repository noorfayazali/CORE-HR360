import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/services/payroll_service.dart';
import 'package:hr360/models/payslip.dart';
import 'package:hr360/services/employee_service.dart';
import 'package:hr360/models/user.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

class PayrollScreen extends StatefulWidget {
  const PayrollScreen({super.key});

  @override
  State<PayrollScreen> createState() => _PayrollScreenState();
}

class _PayrollScreenState extends State<PayrollScreen> {
  final PayrollService _payrollService = PayrollService();
  List<Map<String, dynamic>> _payrollRecords = [];
  List<Payslip> _payslips = [];
  Map<String, dynamic>? _payrollReport;
  Map<String, dynamic>? _employeeReport;
  bool _isLoading = true;
  bool _isProcessingPayroll = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final user = authService.currentUser;

      if (user == null) {
        setState(() {
          _payrollRecords = [];
          _payslips = [];
          _isLoading = false;
        });
        return;
      }

      final employee = await EmployeeService().getEmployeeByUserId(user.id);
      final employeeId = employee?.id ?? user.id;

      final isHR = user.role == UserRole.hr || user.role == UserRole.admin;

      // Load both datasets in parallel
      final results = await Future.wait([
        isHR ? _payrollService.getAllPayroll() : _payrollService.getPayrollByEmployee(employeeId),
        isHR ? _payrollService.getAllPayslips() : _payrollService.getPayslipsByEmployee(employeeId),
      ]);

      if (mounted) {
        setState(() {
          _payrollRecords = (results[0] as List).cast<Map<String, dynamic>>();
          _payslips = results[1] as List<Payslip>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading payroll data: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _refreshData() async {
    setState(() => _isLoading = true);
    await _loadAllData();
  }

  Future<void> _generatePayslip(Map<String, dynamic> payrollRecord) async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) return;

    try {
      // Get the correct employee ID from the payroll record
      final targetEmployeeId = payrollRecord['employeeId'] as String;
      final targetEmployee = await EmployeeService().getEmployeeById(targetEmployeeId);

      await _payrollService.generatePayslip(
        employeeId: targetEmployeeId,
        employeeName: targetEmployee?.fullName ?? 'Employee',
        employeeEmail: targetEmployee?.email ?? '',
        employeePosition: targetEmployee?.designation ?? 'Employee',
        department: targetEmployee?.department ?? 'General',
        basicSalary: payrollRecord['salary'],
        allowances: 0,
        overtime: 0,
        bonuses: payrollRecord['bonuses'],
        incomeTax: 0,
        socialSecurity: 0,
        otherDeductions: payrollRecord['deductions'],
        payPeriodStart: DateTime.parse(payrollRecord['payPeriodStart']),
        payPeriodEnd: DateTime.parse(payrollRecord['payPeriodEnd']),
        paymentDate: DateTime.parse(payrollRecord['paymentDate']),
        companyName: 'HR360 Solutions',
        companyAddress: '123 Business Ave, City, Country',
        companyLogo: '',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payslip generated successfully!')),
        );
        await _loadAllData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generating payslip: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Payroll Management'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Records'),
              Tab(text: 'Payslips'),
              Tab(text: 'Reports'),
              Tab(text: 'Analytics'),
            ],
          ),
          actions: [
            if (Provider.of<AuthService>(context, listen: false).currentUser?.role == UserRole.hr || Provider.of<AuthService>(context, listen: false).currentUser?.role == UserRole.admin)
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: _showProcessPayrollDialog,
                tooltip: 'Process New Payroll',
              ),
          ],
        ),
        body: TabBarView(
          children: [
            _buildPayrollRecordsTab(),
            _buildPayslipsTab(),
            _buildReportsTab(),
            _buildAnalyticsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildPayrollRecordsTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_payrollRecords.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refreshData,
        child: ListView(
          children: const [
            SizedBox(height: 100),
            Center(child: Text('No payroll records found.')),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _payrollRecords.length,
        itemBuilder: (context, index) {
          final record = _payrollRecords[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              title: Text('Pay Period: ${record['payPeriodStart'].substring(0, 10)} - ${record['payPeriodEnd'].substring(0, 10)}'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Salary: \$${record['salary'].toStringAsFixed(2)}'),
                  Text('Bonuses: \$${record['bonuses'].toStringAsFixed(2)}'),
                  Text('Deductions: \$${record['deductions'].toStringAsFixed(2)}'),
                  Text('Net Pay: \$${record['netPay'].toStringAsFixed(2)}'),
                  Text('Payment Date: ${record['paymentDate'].substring(0, 10)}'),
                ],
              ),
              trailing: (Provider.of<AuthService>(context, listen: false).currentUser?.role == UserRole.hr || Provider.of<AuthService>(context, listen: false).currentUser?.role == UserRole.admin)
                  ? ElevatedButton(
                      onPressed: () => _generatePayslip(record),
                      child: const Text('Generate Payslip'),
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }

  Widget _buildPayslipsTab() {
    if (_payslips.isEmpty) {
      return const Center(child: Text('No payslips generated yet.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _payslips.length,
      itemBuilder: (context, index) {
        final payslip = _payslips[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            title: Text('Pay Period: ${payslip.payPeriodStart.toString().substring(0, 10)} - ${payslip.payPeriodEnd.toString().substring(0, 10)}'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Employee: ${payslip.employeeName}'),
                Text('Net Pay: \$${payslip.netPay.toStringAsFixed(2)}'),
                Text('Payment Date: ${payslip.paymentDate.toString().substring(0, 10)}'),
              ],
            ),
            trailing: ElevatedButton(
              onPressed: () {
                // Navigate to payslip detail view
                _showPayslipDetails(payslip);
              },
              child: const Text('View Details'),
            ),
          ),
        );
      },
    );
  }

  void _showPayslipDetails(Payslip payslip) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Payslip Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Employee: ${payslip.employeeName}', style: const TextStyle(fontWeight: FontWeight.bold)),
              Text('Position: ${payslip.employeePosition}'),
              Text('Department: ${payslip.department}'),
              const SizedBox(height: 16),
              Text('Pay Period: ${payslip.payPeriodStart.toString().substring(0, 10)} - ${payslip.payPeriodEnd.toString().substring(0, 10)}'),
              Text('Payment Date: ${payslip.paymentDate.toString().substring(0, 10)}'),
              const SizedBox(height: 16),
              const Text('Earnings:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('Basic Salary: \$${payslip.basicSalary.toStringAsFixed(2)}'),
              Text('Allowances: \$${payslip.allowances.toStringAsFixed(2)}'),
              Text('Overtime: \$${payslip.overtime.toStringAsFixed(2)}'),
              Text('Bonuses: \$${payslip.bonuses.toStringAsFixed(2)}'),
              Text('Gross Salary: \$${payslip.grossSalary.toStringAsFixed(2)}'),
              const SizedBox(height: 16),
              const Text('Deductions:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('Income Tax: \$${payslip.incomeTax.toStringAsFixed(2)}'),
              Text('Social Security: \$${payslip.socialSecurity.toStringAsFixed(2)}'),
              Text('Other Deductions: \$${payslip.otherDeductions.toStringAsFixed(2)}'),
              const SizedBox(height: 16),
              Text('Net Pay: \$${payslip.netPay.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildReportsTab() {
    return RefreshIndicator(
      onRefresh: _loadReports,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              title: const Text('Payroll Summary Report'),
              subtitle: const Text('Overall payroll statistics and totals'),
              trailing: const Icon(Icons.bar_chart),
              onTap: _showPayrollSummaryReport,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              title: const Text('Employee Payroll Report'),
              subtitle: const Text('Detailed report for current employee'),
              trailing: const Icon(Icons.person),
              onTap: _showEmployeePayrollReport,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              title: const Text('Tax Deductions Report'),
              subtitle: const Text('Income tax and social security breakdown'),
              trailing: const Icon(Icons.account_balance),
              onTap: _showTaxReport,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsTab() {
    if (_payrollRecords.isEmpty) {
      return const Center(child: Text('No data available for analytics'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text('Net Pay Trend', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
                    child: LineChart(
                      LineChartData(
                        gridData: FlGridData(show: true),
                        titlesData: FlTitlesData(show: true),
                        borderData: FlBorderData(show: true),
                        lineBarsData: [
                          LineChartBarData(
                            spots: _getNetPaySpots(),
                            isCurved: true,
                            color: Colors.blue,
                            barWidth: 3,
                            belowBarData: BarAreaData(show: false),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text('Payroll Breakdown', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
                    child: PieChart(
                      PieChartData(
                        sections: _getPayrollBreakdownSections(),
                        sectionsSpace: 2,
                        centerSpaceRadius: 40,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildLegend(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<FlSpot> _getNetPaySpots() {
    return _payrollRecords.asMap().entries.map((entry) {
      final index = entry.key.toDouble();
      final record = entry.value;
      return FlSpot(index, record['netPay']);
    }).toList();
  }

  List<PieChartSectionData> _getPayrollBreakdownSections() {
    if (_payrollRecords.isEmpty) return [];

    double totalSalary = 0;
    double totalBonuses = 0;
    double totalDeductions = 0;

    for (var record in _payrollRecords) {
      totalSalary += record['salary'];
      totalBonuses += record['bonuses'];
      totalDeductions += record['deductions'];
    }

    final total = totalSalary + totalBonuses + totalDeductions;
    if (total == 0) return [];

    return [
      PieChartSectionData(
        value: totalSalary,
        title: '${((totalSalary / total) * 100).toStringAsFixed(1)}%',
        color: Colors.blue,
        radius: 60,
      ),
      PieChartSectionData(
        value: totalBonuses,
        title: '${((totalBonuses / total) * 100).toStringAsFixed(1)}%',
        color: Colors.green,
        radius: 60,
      ),
      PieChartSectionData(
        value: totalDeductions,
        title: '${((totalDeductions / total) * 100).toStringAsFixed(1)}%',
        color: Colors.red,
        radius: 60,
      ),
    ];
  }

  Widget _buildLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildLegendItem('Salary', Colors.blue),
        const SizedBox(width: 16),
        _buildLegendItem('Bonuses', Colors.green),
        const SizedBox(width: 16),
        _buildLegendItem('Deductions', Colors.red),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(label),
      ],
    );
  }

  Future<void> _loadReports() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final employeeId = authService.currentUser?.id;

    if (employeeId == null) return;

    try {
      final report = await _payrollService.generatePayrollReport();
      final employeeReport = await _payrollService.generateEmployeePayrollReport(employeeId);

      if (mounted) {
        setState(() {
          _payrollReport = report;
          _employeeReport = employeeReport;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading reports: $e')),
        );
      }
    }
  }

  void _showPayrollSummaryReport() {
    if (_payrollReport == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please refresh reports first')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Payroll Summary Report'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Total Records: ${_payrollReport!['totalRecords']}', style: const TextStyle(fontWeight: FontWeight.bold)),
              Text('Total Gross Salary: \$${_payrollReport!['totalGrossSalary'].toStringAsFixed(2)}'),
              Text('Total Net Pay: \$${_payrollReport!['totalNetPay'].toStringAsFixed(2)}'),
              Text('Total Deductions: \$${_payrollReport!['totalDeductions'].toStringAsFixed(2)}'),
              Text('Total Bonuses: \$${_payrollReport!['totalBonuses'].toStringAsFixed(2)}'),
              Text('Average Net Pay: \$${_payrollReport!['averageNetPay'].toStringAsFixed(2)}'),
              Text('Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(_payrollReport!['reportGeneratedAt']))}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showEmployeePayrollReport() {
    if (_employeeReport == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please refresh reports first')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Employee Payroll Report'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Total Payroll Records: ${_employeeReport!['totalPayrollRecords']}', style: const TextStyle(fontWeight: FontWeight.bold)),
              Text('Total Earnings: \$${_employeeReport!['totalEarnings'].toStringAsFixed(2)}'),
              Text('Total Deductions: \$${_employeeReport!['totalDeductions'].toStringAsFixed(2)}'),
              Text('Total Net Pay: \$${_employeeReport!['totalNetPay'].toStringAsFixed(2)}'),
              Text('Average Monthly Pay: \$${_employeeReport!['averageMonthlyPay'].toStringAsFixed(2)}'),
              Text('Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(_employeeReport!['reportGeneratedAt']))}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showTaxReport() {
    if (_payslips.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No payslip data available')),
      );
      return;
    }

    double totalIncomeTax = 0;
    double totalSocialSecurity = 0;

    for (var payslip in _payslips) {
      totalIncomeTax += payslip.incomeTax;
      totalSocialSecurity += payslip.socialSecurity;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tax Deductions Report'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Total Income Tax: \$${totalIncomeTax.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
              Text('Total Social Security: \$${totalSocialSecurity.toStringAsFixed(2)}'),
              Text('Total Tax Deductions: \$${(totalIncomeTax + totalSocialSecurity).toStringAsFixed(2)}'),
              Text('Average Tax per Payslip: ${((_payslips.isNotEmpty) ? ((totalIncomeTax + totalSocialSecurity) / _payslips.length).toStringAsFixed(2) : '0.00')}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _showProcessPayrollDialog() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) return;

    final employees = await EmployeeService().getEmployees();
    if (employees.isEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No employees found')));
      return;
    }

    String? selectedEmployeeId = employees.first.id;

    final basicSalaryController = TextEditingController(text: '0.00');
    final allowancesController = TextEditingController(text: '0.00');
    final overtimeController = TextEditingController(text: '0.00');
    final bonusesController = TextEditingController(text: '0.00');
    final otherDeductionsController = TextEditingController(text: '0.00');

    Future<void> loadSalaryData(String empId) async {
      final structure = await _payrollService.getSalaryStructure(empId);
      if (structure != null) {
        basicSalaryController.text = structure.basicSalary.toStringAsFixed(2);
        allowancesController.text = (structure.hra + structure.da + structure.specialAllowance).toStringAsFixed(2);
        otherDeductionsController.text = structure.totalDeductions.toStringAsFixed(2);
      } else {
        // Fallback to the employee's base salary field
        final emp = employees.firstWhere((e) => e.id == empId, orElse: () => employees.first);
        basicSalaryController.text = emp.salary.toStringAsFixed(2);
        allowancesController.text = '0.00';
        otherDeductionsController.text = '0.00';
      }
    }

    await loadSalaryData(selectedEmployeeId);

    DateTime payPeriodStart = DateTime.now().subtract(const Duration(days: 30));
    DateTime payPeriodEnd = DateTime.now();
    DateTime paymentDate = DateTime.now().add(const Duration(days: 5));

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Process New Payroll'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedEmployeeId,
                  decoration: const InputDecoration(labelText: 'Employee'),
                  items: employees.map((e) {
                    return DropdownMenuItem<String>(
                      value: e.id,
                      child: Text(e.fullName),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        selectedEmployeeId = value;
                      });
                      loadSalaryData(value).then((_) {
                        setState(() {});
                      });
                    }
                  },
                ),
                TextField(
                  controller: basicSalaryController,
                  decoration: const InputDecoration(labelText: 'Basic Salary'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: allowancesController,
                  decoration: const InputDecoration(labelText: 'Allowances'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: overtimeController,
                  decoration: const InputDecoration(labelText: 'Overtime'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: bonusesController,
                  decoration: const InputDecoration(labelText: 'Bonuses'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: otherDeductionsController,
                  decoration: const InputDecoration(labelText: 'Other Deductions'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: payPeriodStart,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) {
                            setState(() => payPeriodStart = picked);
                          }
                        },
                        child: Text('Start: ${DateFormat('yyyy-MM-dd').format(payPeriodStart)}'),
                      ),
                    ),
                    Expanded(
                      child: TextButton(
                      onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: payPeriodEnd,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) {
                            setState(() => payPeriodEnd = picked);
                          }
                        },
                        child: Text('End: ${DateFormat('yyyy-MM-dd').format(payPeriodEnd)}'),
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: paymentDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setState(() => paymentDate = picked);
                    }
                  },
                  child: Text('Payment Date: ${DateFormat('yyyy-MM-dd').format(paymentDate)}'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: _isProcessingPayroll ? null : () {
                final selectedEmployee = employees.firstWhere((e) => e.id == selectedEmployeeId);
                _processPayroll(
                  context,
                  selectedEmployee.id,
                  selectedEmployee.fullName,
                  selectedEmployee.email,
                  selectedEmployee.designation,
                  selectedEmployee.department,
                  double.tryParse(basicSalaryController.text) ?? 0,
                  double.tryParse(allowancesController.text) ?? 0,
                  double.tryParse(overtimeController.text) ?? 0,
                  double.tryParse(bonusesController.text) ?? 0,
                  double.tryParse(otherDeductionsController.text) ?? 0,
                  payPeriodStart,
                  payPeriodEnd,
                  paymentDate,
                );
              },
              child: _isProcessingPayroll
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator())
                  : const Text('Process'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _processPayroll(
    BuildContext dialogContext,
    String employeeId,
    String employeeName,
    String employeeEmail,
    String employeePosition,
    String department,
    double basicSalary,
    double allowances,
    double overtime,
    double bonuses,
    double otherDeductions,
    DateTime payPeriodStart,
    DateTime payPeriodEnd,
    DateTime paymentDate,
  ) async {
    // Pop the dialog synchronously before async operations
    Navigator.pop(dialogContext);
    setState(() => _isProcessingPayroll = true);

    try {
      await _payrollService.processPayroll(
        employeeId: employeeId,
        employeeName: employeeName,
        employeeEmail: employeeEmail,
        employeePosition: employeePosition,
        department: department,
        basicSalary: basicSalary,
        allowances: allowances,
        overtime: overtime,
        bonuses: bonuses,
        otherDeductions: otherDeductions,
        payPeriodStart: payPeriodStart,
        payPeriodEnd: payPeriodEnd,
        paymentDate: paymentDate,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payroll processed successfully!')),
        );
        await _loadAllData();
        await _loadReports();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error processing payroll: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessingPayroll = false);
      }
    }
  }
}
