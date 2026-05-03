import 'package:flutter/material.dart';
import 'package:hr360/widgets/advanced_features/ai_chatbot_widget.dart';

class AIChatbotScreen extends StatelessWidget {
  const AIChatbotScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Chatbot'),
        backgroundColor: Colors.blue[800],
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.of(context).pop(); // Navigate back to dashboard
          },
        ),
      ),
      body: const Padding(
        padding: EdgeInsets.all(16.0),
        child: AIChatbotWidget(),
      ),
    );
  }
}
