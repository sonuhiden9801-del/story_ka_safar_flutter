import 'package:flutter/material.dart';

class StoryMessageBubble extends StatelessWidget {
  final String text;
  final bool isUser;
  const StoryMessageBubble({super.key, required this.text, required this.isUser});
  @override
  Widget build(BuildContext context) {
    final t = (isUser ? 'Aap: ' : '') + text;
    final parts = t.split(RegExp(r'(\([^)]+\))'));
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        color: isUser ? const Color(0xFFE8EEF8) : const Color(0xFFF5F5F5),
    child: RichText(
      text: TextSpan(
        style: const TextStyle(color: Color(0xFF1A1A1A), fontSize: 15),
        children: parts.map((p) => TextSpan(
          text: p,
          style: p.startsWith('(') ? const TextStyle(fontStyle: FontStyle.italic) : null,
        )).toList(),
      ),
    ),
  ),
);
}
}
