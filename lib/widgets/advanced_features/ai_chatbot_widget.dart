import 'package:flutter/material.dart';
import 'package:hr360/services/ai_chatbot_service.dart';

class AIChatbotWidget extends StatefulWidget {
  const AIChatbotWidget({super.key});

  @override
  State<AIChatbotWidget> createState() => _AIChatbotWidgetState();
}

class _AIChatbotWidgetState extends State<AIChatbotWidget> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, String>> _messages = [];
  final AIChatbotService _chatbotService = AIChatbotService();

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final userMessage = _messageController.text.trim();
    setState(() {
      _messages.add({'sender': 'user', 'message': userMessage});
      _messageController.clear();
    });

    try {
      final response = await _chatbotService.sendMessage(userMessage);

      // Add Bot Response to UI
      setState(() {
        _messages.add({'sender': 'bot', 'message': response.text});
      });

      // Handle Action if present
      if (response.actionRoute != null) {
        if (!mounted) return;
        
        // Show a small delay or indication
        await Future.delayed(const Duration(seconds: 1));
        
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(
             content: Text('Navigating to ${response.actionRoute}...'),
             duration: const Duration(seconds: 1),
             backgroundColor: Colors.blueAccent,
           ),
        );
        
        await Future.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;
        
        Navigator.pushNamed(context, response.actionRoute!, arguments: response.actionArgs);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add({'sender': 'bot', 'message': 'Sorry, I encountered an error.'});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.smart_toy, color: Theme.of(context).primaryColor),
                const SizedBox(width: 8),
                Text(
                  'AI Assistant',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              height: 200,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: _messages.isEmpty
                  ? const Center(
                      child: Text('Ask me anything about HR...'),
                    )
                  : ListView.builder(
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final message = _messages[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 4, horizontal: 8),
                          child: Align(
                            alignment: message['sender'] == 'user'
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: message['sender'] == 'user'
                                    ? Theme.of(context).primaryColor
                                    : Colors.grey[300],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                message['message']!,
                                style: TextStyle(
                                  color: message['sender'] == 'user'
                                      ? Colors.white
                                      : Colors.black,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'Type your message...',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _sendMessage,
                  color: Theme.of(context).primaryColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
