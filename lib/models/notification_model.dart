class NotificationModel {
  final String id;
  final String title;
  final String message;
  final String type;
  final String recipientId;
  final String? referenceId;
  final bool isRead;
  final DateTime timestamp;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.recipientId,
    this.referenceId,
    this.isRead = false,
    required this.timestamp,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      type: json['type'] ?? 'info',
      recipientId: json['employeeId'] ?? '', // SQLite uses 'employeeId'
      referenceId: json['referenceId'],
      isRead: json['isRead'] == 1 || json['isRead'] == true,
      timestamp: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'type': type,
      'employeeId': recipientId,
      'referenceId': referenceId,
      'isRead': isRead ? 1 : 0,
      'createdAt': timestamp.toIso8601String(),
    };
  }
}
