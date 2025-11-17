import 'package:flutter/material.dart';

class AutomationScreen extends StatelessWidget {
  const AutomationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Automation")),
      body: const Center(
        child: Text(
          "Automation Page",
          style: TextStyle(fontSize: 22),
        ),
      ),
    );
  }
}
