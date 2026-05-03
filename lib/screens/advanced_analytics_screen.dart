import 'package:flutter/material.dart';
import 'package:hr360/widgets/dashboard/advanced_analytics_widget.dart';

class AdvancedAnalyticsScreen extends StatelessWidget {
  const AdvancedAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advanced Analytics'),
        backgroundColor: Theme.of(context).primaryColor,
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: AdvancedAnalyticsWidget(),
      ),
    );
  }
}
