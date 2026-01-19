import 'package:flutter/material.dart';

class BigText extends StatelessWidget {
  final String text;
  const BigText(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(text,
      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
    );
  }
}
