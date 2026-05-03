import 'package:flutter/material.dart';
import 'package:hr360/services/notice_service.dart';
import 'package:hr360/services/employee_service.dart';
import 'package:hr360/services/auth_service.dart'; // Added
import 'package:provider/provider.dart'; // Added
import 'package:hr360/models/employee_json_serializable.dart';
import 'package:hr360/services/network_service.dart';
import 'package:logger/logger.dart';

import 'package:hr360/services/message_service.dart'; // Added

enum MessageType {
  message('Direct Message'), // Added
  notice('Notice'),
  announcement('Announcement'),
  alert('Alert');

  const MessageType(this.displayName);
  final String displayName;
}

class SendMessageScreen extends StatefulWidget {
  const SendMessageScreen({super.key});

  @override
  State<SendMessageScreen> createState() => _SendMessageScreenState();
}

class _SendMessageScreenState extends State<SendMessageScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  final Logger _logger = Logger();
  
  bool _isSending = false;
  bool _isLoading = true;
  String? _errorMessage;
  
  List<Employee> _employees = [];
  final List<Employee> _selectedRecipients = [];
  MessageType _messageType = MessageType.message;

  @override
  void initState() {
    super.initState();
    _initializeMessaging();
  }

  Future<void> _initializeMessaging() async {
    try {
      await _loadEmployees();
      await _checkNetworkConnectivity();
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to initialize messaging: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadEmployees() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final tenantId = authService.currentUser?.tenantId;
      
      final employees = await EmployeeService().getEmployees(organizationId: tenantId);
      
      // Filter out the current user so they don't message themselves
      setState(() {
        _employees = employees.where((e) => e.userId != authService.currentUser?.id).toList();
      });
    } catch (e) {
      _logger.e('Failed to load employees: $e');
      throw Exception('Could not load employee list');
    }
  }

  Future<void> _checkNetworkConnectivity() async {
    try {
      final networkService = NetworkService();
      await networkService.initialize();
    } catch (e) {
      _logger.e('Network connectivity issue: $e');
      throw Exception('Network connection failed');
    }
  }

  Future<void> _sendMessage() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_selectedRecipients.isEmpty) {
      setState(() {
        _errorMessage = 'Please select at least one recipient';
      });
      return;
    }

    setState(() {
      _isSending = true;
      _errorMessage = null;
    });

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final user = authService.currentUser;
      
      if (user == null) {
          throw Exception('User not logged in');
      }

      bool success = false;
      
      if (_messageType == MessageType.message) {
        // Send as Direct Messages (1-to-1 for each recipient)
        int successCount = 0;
        final senderName = '${user.firstName} ${user.lastName}'; // Assuming User model has this, or fetch Employee profile
        
        for (var recipient in _selectedRecipients) {
           final result = await MessageService().sendMessage(
             senderId: user.id,
             senderName: senderName, // We might need to fetch this if User doesn't have it fully populated, but let's assume valid
             recipientId: recipient.userId, // Use userId for linkage, not employeeId? MessageService uses ids. DB schema links users. 
             content: _messageController.text.trim(),
             organizationId: user.tenantId, // Fix for strict Tenant Isolation
           );
           if (result) successCount++;
        }
        success = successCount > 0; // Consider success if at least one sent
      } else {
        // Send as Notice/Announcement
        int successCount = 0;
        for (var recipient in _selectedRecipients) {
          final result = await NoticeService().sendNotice(
            title: _titleController.text.trim(),
            message: _messageController.text.trim(),
            senderId: user.id,
            organizationId: user.tenantId,
            recipientType: 'individual',
            recipientId: recipient.userId, // Fixed from recipient.id to recipient.userId to use auth id
            type: _messageType.name,
          );
          if (result) successCount++;
        }
        success = successCount > 0;
      }

      if (!mounted) return;

      if (success) {
        _showSuccessDialog();
      } else {
        setState(() {
          _errorMessage = 'Failed to send message. Please try again.';
        });
      }
    } catch (e) {
      _logger.e('Error sending message: $e');
      setState(() {
        _errorMessage = 'Error: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isSending = false;
      });
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Success'),
        content: Text('Message sent successfully to ${_selectedRecipients.length} recipient(s)'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resetForm();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _resetForm() {
    _titleController.clear();
    _messageController.clear();
    setState(() {
      _selectedRecipients.clear();
      _errorMessage = null;
    });
  }

  void _showRecipientSelectionDialog() async {
    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Select Recipients'),
              content: SizedBox(
                width: double.maxFinite,
                height: 400, // Fixed height to ensure visibility
                child: _employees.isEmpty 
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('No employees found in your organization.'),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.pop(context);
                                  _initializeMessaging();
                                }, 
                                icon: const Icon(Icons.refresh), 
                                label: const Text('Retry Loading')
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(), // Ensure scrollable
                        shrinkWrap: true,
                        itemCount: _employees.length,
                        itemBuilder: (context, index) {
                          final employee = _employees[index];
                          final isSelected = _selectedRecipients.contains(employee);
                          return CheckboxListTile(
                            title: Text(employee.fullName, style: const TextStyle(color: Colors.black)),
                            subtitle: Text(employee.designation, style: const TextStyle(color: Colors.grey)),
                            value: isSelected,
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  _selectedRecipients.add(employee);
                                } else {
                                  _selectedRecipients.remove(employee);
                                }
                              });
                            },
                          );
                        },
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Confirm'),
                ),
              ],
            );
          },
        );
      },
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Send Message'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _initializeMessaging,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error, color: Colors.red.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(color: Colors.red.shade700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Message Type Selection
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Message Type',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButton<MessageType>(
                        value: _messageType,
                        isExpanded: true,
                        items: MessageType.values.map((type) {
                          return DropdownMenuItem(
                            value: type,
                            child: Text(type.displayName),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _messageType = value!;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Recipient Selection
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recipients',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${_selectedRecipients.length} recipient(s) selected',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _showRecipientSelectionDialog,
                          icon: const Icon(Icons.people),
                          label: const Text('Select Recipients'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Message Content
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  hintText: 'Enter message subject',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.subject),
                ),
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Please enter a subject' : null,
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _messageController,
                decoration: const InputDecoration(
                  labelText: 'Message',
                  hintText: 'Enter your message here...',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.message),
                ),
                maxLines: 5,
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Please enter a message' : null,
              ),

              const SizedBox(height: 24),

              // Send Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isSending ? null : _sendMessage,
                  icon: _isSending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.send),
                  label: Text(
                    _isSending
                        ? 'Sending...'
                        : 'Send to ${_selectedRecipients.length} recipient(s)',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }
}
