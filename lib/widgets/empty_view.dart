import 'package:flutter/material.dart';


class EmptyView extends StatelessWidget {
  final IconData icon;
  final String text;

  const EmptyView({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: Colors.grey),
          const SizedBox(height: 12),
          Text(text),
        ],
      ),
    );
  }
}
