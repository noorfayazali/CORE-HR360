import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/notifications_service.dart';
import 'package:hr360/services/auth_service.dart';

class NotificationsWidget extends StatelessWidget {
  final Color? iconColor;
  
  const NotificationsWidget({super.key, this.iconColor});

  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationsService>(
      builder: (context, notificationsService, child) {
        return IconButton(
          icon: Stack(
            children: [
              Icon(Icons.notifications_outlined, color: iconColor),
              if (notificationsService.unreadCount > 0)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      notificationsService.unreadCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          onPressed: () {
            _showNotificationsDialog(context);
          },
        );
      },
    );
  }

  void _showNotificationsDialog(BuildContext context) {
    final notificationsService = Provider.of<NotificationsService>(context, listen: false);
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Notifications'),
          content: SizedBox(
            width: double.maxFinite,
            child: notificationsService.notifications.isEmpty
                ? const Center(child: Text('No notifications'))
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: notificationsService.notifications.length,
                    itemBuilder: (context, index) {
                      final notification = notificationsService.notifications[index];
                      return ListTile(
                        leading: Icon(
                          _getNotificationIcon(notification.type),
                          color: _getNotificationColor(notification.type),
                        ),
                        title: Text(notification.title),
                        subtitle: Text(notification.message),
                        trailing: IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            notificationsService.markAsRead(notification.id);
                          },
                        ),
                        onTap: () {
                          notificationsService.markAsRead(notification.id);
                        },
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                final userId = Provider.of<AuthService>(context, listen: false).currentUser?.id ?? '';
                notificationsService.markAllAsRead(userId);
                Navigator.pop(context);
              },
              child: const Text('Mark All Read'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'info':
        return Icons.info_outline;
      case 'warning':
        return Icons.warning_outlined;
      case 'error':
        return Icons.error_outline;
      case 'success':
        return Icons.check_circle_outline;
      default:
        return Icons.notifications_outlined;
    }
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'info':
        return Colors.blue;
      case 'warning':
        return Colors.orange;
      case 'error':
        return Colors.red;
      case 'success':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}
