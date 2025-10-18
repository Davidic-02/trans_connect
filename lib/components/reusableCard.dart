
import 'package:flutter/material.dart';
class Reusablecard extends StatelessWidget {
  final String text;
  final Color color;
  final Color textColor;
  final VoidCallback onPressed;
  const Reusablecard({super.key, this.textColor = Colors.white,    required this.text,
    required this.onPressed, this.color = Colors.blue,});
  @override
  Widget build(BuildContext context) {
    return

      Padding(padding:EdgeInsets.symmetric(vertical: 9), child:
      SizedBox(
      width: double.infinity, // Full width button
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: textColor,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ));
  }
}
