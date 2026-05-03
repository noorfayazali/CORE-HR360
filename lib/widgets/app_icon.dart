import 'package:flutter/material.dart';

class AppIcon extends StatelessWidget {
  final double size;

  const AppIcon({super.key, this.size = 48.0});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0175C2), // Web manifest theme color
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Center(
        child: Text(
          'HR360',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: size / 3,
          ),
        ),
      ),
    );
  }
}
