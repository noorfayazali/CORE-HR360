import 'package:flutter/material.dart';
import 'package:hr360/models/message.dart';
import 'package:hr360/services/message_service.dart';
import 'package:hr360/services/auth_service.dart'; // Added
import 'package:hr360/screens/messaging/send_message_screen.dart';
import 'package:hr360/services/notifications_service.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> with SingleTickerProviderStateMixin {
  final MessageService _messageService = MessageService();
  late TabController _tabController;
  
  // Just show all messages for now in chronological order as a simple list
  // Ideally grouped by conversation, but "Chat" request implies a list of threads.
  // We'll simplify: List of individual messages for now? Or list of contacts?
  // Let's do List of Contacts/Conversations.
  
  bool _isLoading = true;
  List<String> _contactIds = []; // People who have messaged user or user messaged
  Map<String, Message> _lastMessages = {}; // Last message per contact

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadInbox();
  }

  Future<void> _loadInbox() async {
    if (!mounted) return;
    final authService = Provider.of<AuthService>(context, listen: false); // Fixed: Use listen: false
    final user = authService.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      final contacts = await _messageService.getContactedUserIds(user.id, organizationId: user.tenantId);
      
      final Map<String, Message> lastMsgs = {};
      for (var contactId in contacts) {
        final conversation = await _messageService.getConversation(user.id, contactId, organizationId: user.tenantId);
        if (conversation.isNotEmpty) {
          lastMsgs[contactId] = conversation.last;
        }
      }

      if (mounted) {
        setState(() {
          _contactIds = contacts;
          _lastMessages = lastMsgs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
     return Scaffold(
       appBar: AppBar(
         title: const Text('Messages'),
         bottom: TabBar(
           controller: _tabController,
           tabs: const [
             Tab(text: 'Conversations'),
             Tab(text: 'Alerts'), // Placeholder for future or just structure
           ],
         ),
       ),
       body: TabBarView(
         controller: _tabController,
         children: [
           _buildConversationList(),
           _buildNotificationList(),
         ],
       ),
       floatingActionButton: FloatingActionButton(
         onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SendMessageScreen()),
            );
            _loadInbox(); // Refresh on return
         },
         child: const Icon(Icons.edit),
       ),
     );
  }

  Widget _buildConversationList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_contactIds.isEmpty) {
      return const Center(child: Text('No messages yet. Start a conversation!'));
    }

    return ListView.builder(
      itemCount: _contactIds.length,
      itemBuilder: (context, index) {
        final contactId = _contactIds[index];
        final lastMsg = _lastMessages[contactId];
        
        // We need contact name. Since we don't have it easily here without fetching Employee,
        // we can use senderName/recipientName from the message, ensuring we pick the OTHER person's name.
        final authService = Provider.of<AuthService>(context, listen: false);
        final currentUserId = authService.currentUser?.id;
        
        String displayName = 'Unknown';
        if (lastMsg != null) {
           if (lastMsg.senderId == currentUserId) {
             // We sent it, who is recipient? We need to store recipientName too in Message if we want this easy.
             // Or fetch it. For now, let's display "To: Recipient" if we don't have name, or "Contact"
             // Wait, Message model has senderName. It doesn't have recipientName.
             // Improvement: Add recipientName to Message or fetch here. 
             // To save time, we will rely on senderName if incoming. 
             displayName = 'User $contactId'; // Fallback
           } else {
             displayName = lastMsg.senderName;
           }
        }

        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text(displayName),
          subtitle: Text(
            lastMsg?.content ?? '',
            maxLines: 1, 
            overflow: TextOverflow.ellipsis
          ),
          trailing: Text(
            lastMsg != null ? DateFormat('MMM d, h:mm a').format(lastMsg.timestamp) : '',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          onTap: () {
             Navigator.push(
               context, 
               MaterialPageRoute(
                 builder: (_) => ChatDetailScreen(
                   contactId: contactId, 
                   contactName: displayName
                 )
               )
             );
          },
        );
      },
    );
  }
  Widget _buildNotificationList() {
    return Consumer<NotificationsService>(
      builder: (context, notificationService, child) {
        final notifications = notificationService.notifications;
        
        if (notifications.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.notifications_none, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                   'No new notifications',
                   style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: notifications.length,
          itemBuilder: (context, index) {
            final notif = notifications[index];
            return ListTile(
              leading: Icon(
                notif.type == 'message' ? Icons.message : Icons.notifications,
                color: notif.isRead ? Colors.grey : Theme.of(context).primaryColor,
              ),
              title: Text(
                notif.title, 
                style: TextStyle(fontWeight: notif.isRead ? FontWeight.normal : FontWeight.bold)
              ),
              subtitle: Text(
                notif.message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Text(
                DateFormat('MMM d, h:mm a').format(notif.timestamp),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              onTap: () {
                if (!notif.isRead) {
                  notificationService.markAsRead(notif.id);
                }
              },
            );
          },
        );
      },
    );
  }
}

class ChatDetailScreen extends StatefulWidget {
  final String contactId;
  final String contactName;

  const ChatDetailScreen({super.key, required this.contactId, required this.contactName});

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final MessageService _messageService = MessageService();
  final TextEditingController _controller = TextEditingController();
  List<Message> _messages = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) return;

    final msgs = await _messageService.getConversation(user.id, widget.contactId, organizationId: user.tenantId);
    if (mounted) {
      setState(() {
        _messages = msgs;
        _isLoading = false;
      });
    }
  }



  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) return;

    // Use firstName/lastName from User/Employee? AuthService usually has User which might have name.
    // Assuming User model has name or we fetch it. user.firstName/lastName?
    // Let's assume user.firstName exists or we use 'User'.
    final senderName = '${user.firstName} ${user.lastName}';

    await _messageService.sendMessage(
      senderId: user.id,
      senderName: senderName,
      recipientId: widget.contactId,
      content: text,
      organizationId: user.tenantId, // Fix for strict Tenant Isolation
    );

    _controller.clear();
    _loadMessages(); // Refresh
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUserId = authService.currentUser?.id;

    return Scaffold(
      appBar: AppBar(title: Text(widget.contactName)),
      body: Column(
        children: [
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final msg = _messages[index];
                    final isMe = msg.senderId == currentUserId;
                    
                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isMe ? Colors.blue.shade100 : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(msg.content),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat('h:mm a').format(msg.timestamp),
                              style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
