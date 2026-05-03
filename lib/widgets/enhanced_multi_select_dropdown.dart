import 'package:flutter/material.dart';
import 'package:hr360/models/employee_json_serializable.dart';

class EnhancedMultiSelectDropdown extends StatefulWidget {
  final List<Employee> employees;
  final List<Employee> managers;
  final List<Employee> selectedEmployees;
  final ValueChanged<List<Employee>> onSelectionChanged;
  final String labelText;

  const EnhancedMultiSelectDropdown({
    super.key,
    required this.employees,
    required this.managers,
    required this.selectedEmployees,
    required this.onSelectionChanged,
    this.labelText = 'Select Recipients',
  });

  @override
  State<EnhancedMultiSelectDropdown> createState() =>
      _EnhancedMultiSelectDropdownState();
}

class _EnhancedMultiSelectDropdownState
    extends State<EnhancedMultiSelectDropdown> {
  late List<Employee> _selectedEmployees;

  @override
  void initState() {
    super.initState();
    _selectedEmployees = List.from(widget.selectedEmployees);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.labelText,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        _buildDropdownButton(context),
        if (_selectedEmployees.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildSelectedChips(),
        ],
      ],
    );
  }

  Widget _buildDropdownButton(BuildContext context) {
    return InkWell(
      onTap: () => _showEnhancedSelectionDialog(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade400),
          borderRadius: BorderRadius.circular(8),
          color: Colors.grey.shade50,
        ),
        child: Row(
          children: [
            Expanded(
              child: _selectedEmployees.isEmpty
                  ? Text(
                      'Choose employees or managers...',
                      style: TextStyle(color: Colors.grey.shade600),
                    )
                  : Text(
                      '${_selectedEmployees.length} recipient(s) selected',
                      style: const TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
            ),
            const Icon(Icons.arrow_drop_down, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: _selectedEmployees.map((employee) {
        return Chip(
          label: Text(
            employee.fullName,
            style: const TextStyle(fontSize: 12),
          ),
          backgroundColor: _getChipColor(employee),
          deleteIcon: const Icon(Icons.close, size: 16),
          onDeleted: () {
            setState(() {
              _selectedEmployees.remove(employee);
              widget.onSelectionChanged(_selectedEmployees);
            });
          },
        );
      }).toList(),
    );
  }

  Color _getChipColor(Employee employee) {
    return widget.managers.contains(employee)
        ? Colors.orange.shade100
        : Colors.blue.shade100;
  }

  void _showEnhancedSelectionDialog(BuildContext context) {
    final List<Employee> tempSelected = List.from(_selectedEmployees);
    final allRecipients = [...widget.employees, ...widget.managers];
    final uniqueRecipients = allRecipients.toSet().toList();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Recipients'),
          contentPadding: const EdgeInsets.all(0),
          content: SizedBox(
            width: double.maxFinite,
            height: 500,
            child: Column(
              children: [
                // Quick selection buttons
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      _buildQuickSelectButton(
                        'All Employees',
                        () =>
                            _selectAllEmployees(tempSelected, uniqueRecipients),
                        tempSelected,
                      ),
                      const SizedBox(width: 8),
                      _buildQuickSelectButton(
                        'All Managers',
                        () => _selectAllManagers(tempSelected),
                        tempSelected,
                      ),
                      const SizedBox(width: 8),
                      _buildQuickSelectButton(
                        'Clear All',
                        () => tempSelected.clear(),
                        tempSelected,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                // Search and filter
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search employees...',
                      prefixIcon: Icon(Icons.search),
                      border: InputBorder.none,
                    ),
                    onChanged: (query) {
                      // Implement search functionality if needed
                    },
                  ),
                ),
                const Divider(height: 1),
                // Employee list
                Expanded(
                  child: StatefulBuilder(
                    builder: (context, setState) {
                      return ListView.builder(
                        itemCount: uniqueRecipients.length,
                        itemBuilder: (context, index) {
                          final employee = uniqueRecipients[index];
                          final isManager = widget.managers.contains(employee);
                          final isSelected = tempSelected.contains(employee);

                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isManager
                                  ? Colors.orange.shade100
                                  : Colors.blue.shade100,
                              child: Text(
                                employee.firstName[0].toUpperCase(),
                                style: TextStyle(
                                  color: isManager
                                      ? Colors.orange.shade800
                                      : Colors.blue.shade800,
                                ),
                              ),
                            ),
                            title: Text(employee.fullName),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(employee.designation),
                                if (isManager)
                                  const Text(
                                    'Manager',
                                    style: TextStyle(
                                      color: Colors.orange,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                            trailing: Checkbox(
                              value: isSelected,
                              onChanged: (value) {
                                setState(() {
                                  if (value == true) {
                                    if (!tempSelected.contains(employee)) {
                                      tempSelected.add(employee);
                                    }
                                  } else {
                                    tempSelected.remove(employee);
                                  }
                                });
                              },
                            ),
                          );
                        },
                      );
                    },
                  ),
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
              onPressed: () {
                setState(() {
                  _selectedEmployees = List.from(tempSelected);
                  widget.onSelectionChanged(_selectedEmployees);
                });
                Navigator.pop(context);
              },
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildQuickSelectButton(
    String label,
    VoidCallback onPressed,
    List<Employee> currentSelection,
  ) {
    return OutlinedButton(
      onPressed: onPressed,
      child: Text(label),
    );
  }

  void _selectAllEmployees(
      List<Employee> tempSelected, List<Employee> allRecipients) {
    tempSelected.clear();
    tempSelected.addAll(allRecipients);
  }

  void _selectAllManagers(List<Employee> tempSelected) {
    tempSelected.clear();
    tempSelected.addAll(widget.managers);
  }
}
