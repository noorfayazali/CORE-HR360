import 'package:flutter/material.dart';

class TicketScreen extends StatelessWidget {
  const TicketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Raise Ticket'),
      ),
      body: const Center(
        child: Text('Raise Ticket feature coming soon'),
      ),
    );
  }
}
