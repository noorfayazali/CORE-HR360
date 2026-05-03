class Notice {
  final String id;
  final String title;
  final String message;
  final String type;
  final String senderId;
  final String? organizationId;
  final String? recipientType;
  final String? recipientId;
  final DateTime postedDate;
  final DateTime? expiryDate;
  final bool isRead;

  Notice({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.senderId,
    this.organizationId,
    this.recipientType,
    this.recipientId,
    required this.postedDate,
    this.expiryDate,
    this.isRead = false,
  });

  factory Notice.fromJson(Map<String, dynamic> json) {
    return Notice(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      type: json['type'] ?? 'info',
      senderId: json['senderId'] ?? '',
      organizationId: json['organization_id'] ?? json['organizationId'],
      recipientType: json['recipient_type'] ?? json['recipientType'] ?? 'all',
      recipientId: json['recipient_id'] ?? json['recipientId'],
      postedDate: DateTime.tryParse(json['createdAt'] ?? json['postedDate'] ?? '') ?? DateTime.now(),
      expiryDate: json['expiryDate'] != null ? DateTime.tryParse(json['expiryDate']) : null,
      isRead: json['isRead'] == 1 || json['isRead'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'type': type,
      'senderId': senderId,
      'organization_id': organizationId,
      'recipient_type': recipientType,
      'recipient_id': recipientId,
      'createdAt': postedDate.toIso8601String(),
      'expiryDate': expiryDate?.toIso8601String(),
      'isRead': isRead ? 1 : 0,
    };
  }
}
