import 'package:flutter/material.dart';

class AccessibilityScreen extends StatefulWidget {
  const AccessibilityScreen({super.key});

  @override
  State<AccessibilityScreen> createState() => _AccessibilityScreenState();
}

class _AccessibilityScreenState extends State<AccessibilityScreen> {
  double textScale = 1.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Accessibility")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text("Text Size", style: TextStyle(fontSize: 20)),
            Slider(
              value: textScale,
              min: 0.8,
              max: 1.5,
              onChanged: (v) => setState(() => textScale = v),
            ),
            const SizedBox(height: 20),
            Text(
              "Sample Text Preview",
              textScaleFactor: textScale,
              style: const TextStyle(fontSize: 18),
            )
          ],
        ),
      ),
    );
  }
}
