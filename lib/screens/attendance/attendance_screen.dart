import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/attendance_service.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:fl_chart/fl_chart.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final AttendanceService _attendanceService = AttendanceService();
  bool _isCheckedIn = false;
  String? _attendanceId;
  List<Map<String, dynamic>> _attendanceHistory = [];
  List<Map<String, dynamic>> _teamAttendance = [];
  Map<String, dynamic>? _attendanceReport;
  Map<String, dynamic>? _monthlyReport;
  bool _isLoading = true;
  bool _isCheckingIn = false;
  Position? _currentPosition;

  @override
  void initState() {
    super.initState();
    _attendanceService.initialize(); // Ensure database is initialized
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      // Load attendance status
      await _loadAttendanceStatus();

      // Load attendance history
      _attendanceHistory =
          await _attendanceService.getAttendanceByEmployee(user.id);

      // Generate attendance report for last 30 days
      _attendanceReport = await _attendanceService.generateAttendanceReport(
        employeeId: user.id,
        startDate: DateTime.now().subtract(const Duration(days: 30)),
        endDate: DateTime.now(),
      );

      // Generate monthly report
      _monthlyReport = await _attendanceService.generateMonthlyReport(
        employeeId: user.id,
        year: DateTime.now().year,
        month: DateTime.now().month,
      );

      // Load team attendance if HR/Admin
      if (user.isHR || user.isAdmin) {
        if (user.tenantId != null) {
          _teamAttendance = await _attendanceService.getTodayAttendance(user.tenantId!);
        } else {
          // Fallback if tenantId is missing but they have rights
          _teamAttendance = [];
        }
      }
    } catch (e) {
      debugPrint('Error loading attendance data: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadAttendanceStatus() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) return;

    final attendanceList =
        await _attendanceService.getAttendanceByEmployee(user.id);
    if (attendanceList.isNotEmpty) {
      final latest = attendanceList.first;
      if (latest['checkOutTime'] == null) {
        setState(() {
          _isCheckedIn = true;
          _attendanceId = latest['id'];
        });
      }
    }
  }

  Future<void> _handleCheckInOut() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) return;

    setState(() => _isCheckingIn = true);

    try {
      if (_isCheckedIn) {
        // Check out
        if (_attendanceId != null) {
          await _attendanceService.checkOut(
            attendanceId: _attendanceId!,
            checkOutTime: DateTime.now(),
          );
          if (mounted) {
            setState(() {
              _isCheckedIn = false;
              _attendanceId = null;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Checked out successfully!')),
            );
          }
        }
      } else {
        // Get current location
        Position? position;
        try {
          position = await _attendanceService.getCurrentLocation();
          if (mounted) {
            setState(() => _currentPosition = position);
          }
        } catch (e) {
          // Location not available, continue without it
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text(
                      'Location not available, checking in without location verification')),
            );
          }
        }

        // Check in with location
        await _attendanceService.checkInWithLocation(
          employeeId: user.id,
          organizationId: user.organizationId ?? '',
          date: DateTime.now(),
          checkInTime: DateTime.now(),
          latitude: position?.latitude,
          longitude: position?.longitude,
        );

        // Get the latest attendance record to set the ID
        final attendanceList =
            await _attendanceService.getAttendanceByEmployee(user.id);
        if (attendanceList.isNotEmpty && mounted) {
          setState(() {
            _isCheckedIn = true;
            _attendanceId = attendanceList.first['id'];
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Checked in successfully!')),
          );
        }
      }

      // Refresh data
      await _loadAllData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCheckingIn = false);
      }
    }
  }

  Future<void> _refreshData() async {
    await _loadAllData();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;
    final isHR = user != null && (user.isHR || user.isAdmin);

    return DefaultTabController(
      length: isHR ? 5 : 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Attendance Management'),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              if (isHR) const Tab(text: 'Team Dashboard'),
              const Tab(text: 'Clock In/Out'),
              const Tab(text: 'History'),
              const Tab(text: 'Reports'),
              const Tab(text: 'Analytics'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            if (isHR) _buildTeamDashboardTab(),
            _buildClockInOutTab(),
            _buildHistoryTab(),
            _buildReportsTab(),
            _buildAnalyticsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamDashboardTab() {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: _teamAttendance.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 100),
                Center(child: Text('No team attendance records for today.')),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _teamAttendance.length,
              itemBuilder: (context, index) {
                final record = _teamAttendance[index];
                final checkInTime = DateTime.parse(record['checkInTime']);
                final checkOutTime = record['checkOutTime'] != null
                    ? DateTime.parse(record['checkOutTime'])
                    : null;
                final name = '${record['firstName']} ${record['lastName']}';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.2),
                      child: Text(name[0], style: TextStyle(color: Theme.of(context).primaryColor)),
                    ),
                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${record['designation']} - ${record['department']}'),
                        const SizedBox(height: 4),
                        Text('Checked In: ${DateFormat('HH:mm').format(checkInTime)}'),
                        if (checkOutTime != null)
                          Text('Checked Out: ${DateFormat('HH:mm').format(checkOutTime)}'),
                      ],
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: record['status'] == 'Present' ? Colors.green.shade100 : Colors.red.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            record['status'] ?? 'Unknown',
                            style: TextStyle(
                              fontSize: 12,
                              color: record['status'] == 'Present' ? Colors.green.shade800 : Colors.red.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildClockInOutTab() {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      _isCheckedIn ? Icons.logout : Icons.login,
                      size: 64,
                      color: _isCheckedIn ? Colors.red : Colors.green,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _isCheckedIn
                          ? 'Currently Checked In'
                          : 'Ready to Check In',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    if (_isCheckedIn && _attendanceId != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Check-in time: ${DateFormat('HH:mm:ss').format(DateTime.now())}',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isCheckingIn ? null : _handleCheckInOut,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              _isCheckedIn ? Colors.red : Colors.green,
                        ),
                        child: _isCheckingIn
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : Text(
                                _isCheckedIn ? 'Clock Out' : 'Clock In',
                                style: const TextStyle(fontSize: 18),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_currentPosition != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Location Information',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                          'Latitude: ${_currentPosition!.latitude.toStringAsFixed(6)}'),
                      Text(
                          'Longitude: ${_currentPosition!.longitude.toStringAsFixed(6)}'),
                      Text(
                          'Accuracy: ${_currentPosition!.accuracy.toStringAsFixed(1)}m'),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_attendanceHistory.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refreshData,
        child: ListView(
          children: const [
            SizedBox(height: 100),
            Center(child: Text('No attendance records found.')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _attendanceHistory.length,
        itemBuilder: (context, index) {
          final record = _attendanceHistory[index];
          final checkInTime = DateTime.parse(record['checkInTime']);
          final checkOutTime = record['checkOutTime'] != null
              ? DateTime.parse(record['checkOutTime'])
              : null;

          Duration? workedDuration;
          if (checkOutTime != null) {
            workedDuration = checkOutTime.difference(checkInTime);
          }

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              title: Text(DateFormat('EEEE, MMMM d, yyyy').format(checkInTime)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      'Check-in: ${DateFormat('HH:mm:ss').format(checkInTime)}'),
                  if (checkOutTime != null)
                    Text(
                        'Check-out: ${DateFormat('HH:mm:ss').format(checkOutTime)}'),
                  if (workedDuration != null)
                    Text(
                        'Hours worked: ${workedDuration.inHours}h ${workedDuration.inMinutes.remainder(60)}m'),
                  Text('Status: ${record['status']}'),
                  if (record['locationVerified'] == true)
                    const Row(
                      children: [
                        Icon(Icons.location_on, size: 16, color: Colors.green),
                        SizedBox(width: 4),
                        Text('Location verified',
                            style: TextStyle(color: Colors.green)),
                      ],
                    ),
                ],
              ),
              trailing: Icon(
                record['status'] == 'present'
                    ? Icons.check_circle
                    : Icons.cancel,
                color:
                    record['status'] == 'present' ? Colors.green : Colors.red,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildReportsTab() {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_attendanceReport != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Attendance Summary',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    Text('Total Days: ${_attendanceReport!['totalDays']}'),
                    Text('Present Days: ${_attendanceReport!['presentDays']}'),
                    Text('Absent Days: ${_attendanceReport!['absentDays']}'),
                    Text('Attendance Rate: ${(_attendanceReport!['attendancePercentage'] as double).toStringAsFixed(1)}%'),
                    Text('Total Hours: ${(_attendanceReport!['totalHours'] as double).toStringAsFixed(1)}h'),
                    Text('Overtime Hours: ${(_attendanceReport!['overtimeHours'] as double).toStringAsFixed(1)}h'),
                    Text('Average Hours/Day: ${(_attendanceReport!['averageHoursPerDay'] as double).toStringAsFixed(1)}h'),
                  ],
                ),
              ),
            ),
          if (_monthlyReport != null && _monthlyReport!['employeeStats'] != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Report - ${DateFormat('MMMM yyyy').format(DateTime.now())}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    ...(_monthlyReport!['employeeStats'] as List<dynamic>? ?? []).map((stat) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text('${stat['employeeName']}: ${stat['presentDays']}/${stat['totalDays']} days present'),
                      );
                    }),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsTab() {
    if (_attendanceHistory.isEmpty) {
      return const Center(child: Text('No data available for analytics'));
    }

    // Calculate weekly attendance data
    final weeklyData = _calculateWeeklyAttendance();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    'Weekly Attendance Trend',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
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
                            spots: weeklyData,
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
                  const Text(
                    'Attendance Distribution',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
                    child: PieChart(
                      PieChartData(
                        sections: _getAttendanceDistributionSections(),
                        sectionsSpace: 2,
                        centerSpaceRadius: 40,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLegendItem('Present', Colors.green),
                      const SizedBox(width: 16),
                      _buildLegendItem('Absent', Colors.red),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<FlSpot> _calculateWeeklyAttendance() {
    final now = DateTime.now();
    final spots = <FlSpot>[];

    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dayRecords = _attendanceHistory.where((record) {
        final recordDate = DateTime.parse(record['date']);
        return recordDate.year == date.year &&
            recordDate.month == date.month &&
            recordDate.day == date.day;
      }).toList();

      final presentCount =
          dayRecords.where((r) => r['status'] == 'present').length;
      spots.add(FlSpot((6 - i).toDouble(), presentCount.toDouble()));
    }

    return spots;
  }

  List<PieChartSectionData> _getAttendanceDistributionSections() {
    int present = 0;
    int absent = 0;

    for (var record in _attendanceHistory) {
      if (record['status'] == 'present') {
        present++;
      } else {
        absent++;
      }
    }

    final total = present + absent;
    if (total == 0) return [];

    return [
      PieChartSectionData(
        value: present.toDouble(),
        title: '${((present / total) * 100).toStringAsFixed(1)}%',
        color: Colors.green,
        radius: 60,
      ),
      PieChartSectionData(
        value: absent.toDouble(),
        title: '${((absent / total) * 100).toStringAsFixed(1)}%',
        color: Colors.red,
        radius: 60,
      ),
    ];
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
}
