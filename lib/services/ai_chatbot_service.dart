import 'dart:async';
import 'package:hr360/services/unified_database_service.dart';
import 'package:hr360/routes/app_routes.dart';
import 'package:uuid/uuid.dart';

/// Chat message model
class ChatMessage {
  final String id;
  final String userId;
  final String message;
  final String response;
  final DateTime timestamp;
  final String intent;
  final double confidence;
  
  ChatMessage({
    required this.id,
    required this.userId,
    required this.message,
    required this.response,
    required this.timestamp,
    required this.intent,
    required this.confidence,
  });
  
  Map<String, dynamic> toMap() => {
    'id': id,
    'userId': userId,
    'message': message,
    'response': response,
    'timestamp': timestamp.toIso8601String(),
    'intent': intent,
    'confidence': confidence,
  };
  
  factory ChatMessage.fromMap(Map<String, dynamic> map) => ChatMessage(
    id: map['id'],
    userId: map['userId'],
    message: map['message'],
    response: map['response'],
    timestamp: DateTime.parse(map['timestamp']),
    intent: map['intent'],
    confidence: map['confidence'],
  );
}

class ChatResponse {
  final String text;
  final String? actionRoute;
  final Map<String, dynamic>? actionArgs;

  ChatResponse(this.text, {this.actionRoute, this.actionArgs});
}

/// Intent classification for HR queries
class IntentClassifier {
  static const Map<String, List<String>> intents = {
    'leave_balance': ['leave balance', 'how many leaves', 'remaining leaves', 'sick leave', 'vacation leave'],
    'salary_info': ['salary', 'pay slip', 'monthly salary', 'deductions', 'bonus'],
    'attendance': ['attendance', 'check in', 'check out', 'late', 'absent'],
    'profile_info': ['profile', 'personal details', 'update information', 'contact details'],
    'holiday_list': ['holidays', 'public holidays', 'office holidays', 'calendar'],
    'policy_info': ['policy', 'company policy', 'hr policy', 'rules', 'guidelines'],
    'performance': ['performance', 'review', 'appraisal', 'feedback', 'rating'],
    'training': ['training', 'course', 'learning', 'skill development', 'workshop'],
    'general_help': ['help', 'support', 'contact', 'assistance', 'how to'],
  };
  
  static String classifyIntent(String message) {
    final lowerMessage = message.toLowerCase();
    
    for (final entry in intents.entries) {
      for (final keyword in entry.value) {
        if (lowerMessage.contains(keyword)) {
          return entry.key;
        }
      }
    }
    
    return 'general_help';
  }
  
  static double calculateConfidence(String message, String intent) {
    final lowerMessage = message.toLowerCase();
    final keywords = intents[intent] ?? [];
    
    int matches = 0;
    for (final keyword in keywords) {
      if (lowerMessage.contains(keyword)) {
        matches++;
      }
    }
    
    return matches > 0 ? (matches / keywords.length) : 0.1;
  }
}

/// Response templates for different intents
class ResponseTemplates {
  static String getLeaveBalanceResponse(Map<String, dynamic> employee) {
    return '''
Based on your profile, here are your current leave balances:

• Annual Leave: ${employee['annualLeave'] ?? 0} days remaining
• Sick Leave: ${employee['sickLeave'] ?? 0} days remaining  
• Casual Leave: ${employee['casualLeave'] ?? 0} days remaining
• Maternity/Paternity Leave: ${employee['maternityLeave'] ?? 0} days remaining

You can apply for leaves through the "Leaves" section in the app.
    ''';
  }
  
  static String getSalaryInfoResponse(Map<String, dynamic> employee) {
    return '''
Your salary information:

• Basic Salary: â‚¹${employee['salary'] ?? 0}
• Last Updated: ${employee['lastSalaryUpdate'] ?? 'Not available'}
• Next Pay Date: ${employee['nextPayDate'] ?? 'Not scheduled'}

You can download your latest payslip from the "Payroll" section.
    ''';
  }
  
  static String getAttendanceResponse(Map<String, dynamic> employee) {
    return '''
Your attendance summary:

• This Month: ${employee['presentDays'] ?? 0} present, ${employee['absentDays'] ?? 0} absent
• Current Status: ${employee['todayStatus'] ?? 'Not checked in'}
• Average Check-in Time: ${employee['avgCheckIn'] ?? 'Not available'}

Check your detailed attendance in the "Attendance" section.
    ''';
  }
  
  static String getHolidayListResponse() {
    return '''
Upcoming holidays:

• Republic Day: January 26, 2024 (Friday)
• Holi: March 25, 2024 (Monday)
• Good Friday: March 29, 2024 (Friday)
• Eid al-Fitr: April 10, 2024 (Wednesday)
• Independence Day: August 15, 2024 (Thursday)
• Diwali: November 1, 2024 (Friday)
• Christmas: December 25, 2024 (Wednesday)

For complete holiday calendar, visit the "Calendar" section.
    ''';
  }
  
  static String getPolicyInfoResponse(String policyType) {
    final policies = {
      'leave': '''
Leave Policy:
• Annual Leave: 24 days per year
• Sick Leave: 12 days per year
• Casual Leave: 12 days per year
• Maternity Leave: 26 weeks
• Paternity Leave: 15 days
• All leaves must be approved by your manager
      ''',
      'attendance': '''
Attendance Policy:
• Office hours: 9:30 AM - 6:30 PM
• Late coming: After 10:00 AM
• Half day: After 1:00 PM
• Weekly off: Saturday & Sunday
      ''',
      'remote': '''
Remote Work Policy:
• Maximum 2 days per week
• Must be approved by manager
• Must be available during office hours
• Daily check-in required
      ''',
    };
    
    return policies[policyType] ?? 'Please specify which policy you want to know about (leave, attendance, remote work, etc.)';
  }
}

/// Enhanced AI Chatbot Service for HR360
/// Provides intelligent HR support with natural language processing
class AIChatbotService {
  final UnifiedDatabaseService _database = UnifiedDatabaseService();
  final Uuid _uuid = const Uuid();

  // Legacy Knowledge Base for Quick Actions
  final Map<String, ChatResponse> _knowledgeBase = {
    'leave': ChatResponse('I can help with leaves. Do you want to "Apply for Leave" or check "Leave Balance"?', actionRoute: AppRoutes.leaves),
    'apply for leave': ChatResponse('Taking you to the comprehensive Leave Application form.', actionRoute: AppRoutes.leaves),
    'sick leave': ChatResponse('Navigating to Leave Application...', actionRoute: AppRoutes.leaves),
    
    'salary': ChatResponse('Opening your Payroll records to view salary details.', actionRoute: AppRoutes.payroll),
    'payslip': ChatResponse('You can download your recent payslips here.', actionRoute: AppRoutes.payroll),
    
    'candidate': ChatResponse('Opening the Recruitment Dashboard.', actionRoute: AppRoutes.recruitment),
    'job': ChatResponse('We have open positions in Engineering and Sales. Would you like to view candidates?', actionRoute: AppRoutes.recruitment),
    'interview': ChatResponse('Going to the Interview Scheduler.', actionRoute: AppRoutes.recruitment),
    
    'notice': ChatResponse('Checking the Notice Board for latest updates.', actionRoute: AppRoutes.noticeBoard),
    'profile': ChatResponse('Opening your personal profile.', actionRoute: AppRoutes.profile),
    'logout': ChatResponse('You can logout from the Settings menu.', actionRoute: AppRoutes.settings),
  };
  
  /// Send Message (Unified Interface)
  Future<ChatResponse> sendMessage(String message, {String userId = 'current_user'}) async {
    final lowerMessage = message.toLowerCase();

    // 1. Check Legacy Knowledge Base for Actions
    for (var key in _knowledgeBase.keys) {
      if (lowerMessage.contains(key) && _knowledgeBase[key]!.actionRoute != null) {
        // Return immediately if there's an action, but maybe log it?
        return _knowledgeBase[key]!;
      }
    }

    // 2. Use Enhanced Processing if no direct action map
    try {
      final chatMessage = await processMessage(userId, message);
      return ChatResponse(chatMessage.response);
    } catch (e) {
      return ChatResponse("I'm having trouble connecting to the database. But I'm here to help!");
    }
  }


  /// Process user message and generate response (Enhanced Logic)
  Future<ChatMessage> processMessage(String userId, String message) async {
    final intent = IntentClassifier.classifyIntent(message);
    final confidence = IntentClassifier.calculateConfidence(message, intent);
    
    final response = await _generateResponse(userId, intent, message);
    
    final chatMessage = ChatMessage(
      id: _uuid.v4(),
      userId: userId,
      message: message,
      response: response,
      timestamp: DateTime.now(),
      intent: intent,
      confidence: confidence,
    );
    
    await _saveChatMessage(chatMessage);
    return chatMessage;
  }
  
  /// Generate intelligent response based on intent
  Future<String> _generateResponse(String userId, String intent, String originalMessage) async {
    try {
      // In a real app, we'd get the actual logged in user's ID
      // For now, we'll try to find a generic employee or the first one if userId is generic
      Map<String, dynamic> employee = {};
      if (userId == 'current_user') {
          // fetch first employee as fallback
         final db = _database.db;
         final result = await db.query('employees', limit: 1);
         if (result.isNotEmpty) {
             employee = result.first; 
             // Add mock leave balances if needed
             employee['annualLeave'] = 12;
             employee['sickLeave'] = 5;
         }
      } else {
         employee = await _getEmployeeByUserId(userId);
      }
      
      switch (intent) {
        case 'leave_balance':
          return ResponseTemplates.getLeaveBalanceResponse(employee);
          
        case 'salary_info':
          return ResponseTemplates.getSalaryInfoResponse(employee);
          
        case 'attendance':
          return ResponseTemplates.getAttendanceResponse(employee);
          
        case 'holiday_list':
          return ResponseTemplates.getHolidayListResponse();
          
        case 'policy_info':
          final policyType = _extractPolicyType(originalMessage);
          return ResponseTemplates.getPolicyInfoResponse(policyType);
          
        case 'profile_info':
          return _getProfileInfoResponse(employee);
          
        case 'performance':
          return await _getPerformanceResponse(userId);
          
        case 'training':
          return await _getTrainingResponse(userId);
          
        default:
          return _getGeneralHelpResponse();
      }
    } catch (e) {
      return 'I apologize, but I encountered an error processing your request. Please try again or contact HR directly.';
    }
  }
  
  /// Extract policy type from message
  String _extractPolicyType(String message) {
    final lowerMessage = message.toLowerCase();
    
    if (lowerMessage.contains('leave')) return 'leave';
    if (lowerMessage.contains('attendance')) return 'attendance';
    if (lowerMessage.contains('remote') || lowerMessage.contains('work from home')) return 'remote';
    
    return 'general';
  }
  
  /// Get employee by user ID
  Future<Map<String, dynamic>> _getEmployeeByUserId(String userId) async {
    final db = _database.db;
    
    final result = await db.rawQuery('''
      SELECT e.*, 
             COALESCE(l.annual_leave, 0) as annualLeave,
             COALESCE(l.sick_leave, 0) as sickLeave,
             COALESCE(l.casual_leave, 0) as casualLeave,
             COALESCE(l.maternity_leave, 0) as maternityLeave
      FROM employees e
      LEFT JOIN leave_balances l ON e.id = l.employee_id
      WHERE e.user_id = ?
    ''', [userId]);
    
    return result.isNotEmpty ? result.first : {};
  }
  
  /// Get profile info response
  String _getProfileInfoResponse(Map<String, dynamic> employee) {
    return '''
Your profile information:

• Name: ${employee['first_name'] ?? ''} ${employee['last_name'] ?? ''}
• Employee ID: ${employee['employee_id'] ?? 'Not assigned'}
• Email: ${employee['email'] ?? 'Not provided'}
• Department: ${employee['department'] ?? 'Not assigned'}
• Designation: ${employee['designation'] ?? 'Not assigned'}
• Joining Date: ${employee['joining_date'] ?? 'Not provided'}
• Phone: ${employee['phone_number'] ?? 'Not provided'}

You can update your profile information in the "Profile" section.
    ''';
  }
  
  /// Get performance response
  Future<String> _getPerformanceResponse(String userId) async {
    final db = _database.db;
    
    final result = await db.rawQuery('''
      SELECT AVG(ratings) as avgRating, COUNT(*) as totalReviews
      FROM performance p
      JOIN employees e ON p.employee_id = e.id
      WHERE e.user_id = ?
    ''', [userId]);
    
    if (result.isNotEmpty && result.first['avgRating'] != null) {
      final avgRating = (result.first['avgRating'] as double).toStringAsFixed(1);
      final totalReviews = result.first['totalReviews'] as int;
      
      return '''
Your performance summary:

• Average Rating: $avgRating/5.0
• Total Reviews: $totalReviews
• Last Review: Check the "Performance" section for detailed feedback

Keep up the great work!
      ''';
    }
    
    return 'No performance reviews found. Contact your manager for feedback.';
  }
  
  /// Get training response
  Future<String> _getTrainingResponse(String userId) async {
    final db = _database.db;
    
    final result = await db.rawQuery('''
      SELECT t.title, t.start_date, t.status
      FROM training t
      JOIN employees e ON t.employee_id = e.id
      WHERE e.user_id = ? AND t.start_date >= date('now')
      ORDER BY t.start_date
      LIMIT 5
    ''', [userId]);
    
    if (result.isNotEmpty) {
      final trainings = result.map((e) => 
        '• ${e['title']} - ${e['start_date']} (${e['status']})'
      ).join('\n');
      
      return '''
Your upcoming trainings:

$trainings

Check the "Training" section for complete details and registration.
      ''';
    }
    
    return 'No upcoming trainings scheduled. Check the "Training" section for available courses.';
  }
  
  /// Get general help response
  String _getGeneralHelpResponse() {
    return '''
I'm here to help! Here are some things I can assist you with:

• **Leave Balance**: "What's my leave balance?"
• **Salary Info**: "Show me my salary details"
• **Attendance**: "My attendance summary"
• **Holidays**: "List upcoming holidays"
• **Profile**: "Show my profile information"
• **Performance**: "My performance reviews"
• **Training**: "Available training programs"
• **Policies**: "Tell me about leave policy"

Just ask me anything related to HR and I'll do my best to help!

For advanced AI assistance, I can also help with complex queries using OpenAI integration.
    ''';
  }
  
  /// Save chat message to database
  Future<void> _saveChatMessage(ChatMessage message) async {
    try {
        final db = _database.db;
        // Check if table exists first/handled by init service usually?
        // Basic insert
        await db.insert('chat_messages', {
        'id': message.id,
        'user_id': message.userId,
        'message': message.message,
        'response': message.response,
        'timestamp': message.timestamp.toIso8601String(),
        'intent': message.intent,
        'confidence': message.confidence,
        });
    } catch (e) {
        // Silent fail for logging if DB not ready
    }
  }
  
  /// Get chat history for a user
  Future<List<ChatMessage>> getChatHistory(String userId, {int limit = 50}) async {
    final db = _database.db;
    
    final result = await db.query(
      'chat_messages',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'timestamp DESC',
      limit: limit,
    );
    
    return result.map((e) => ChatMessage.fromMap(e)).toList();
  }
}
