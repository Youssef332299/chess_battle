import 'package:flutter/material.dart';
import '../colors/app_colors.dart';

class ActionBtn extends StatelessWidget {
  ActionBtn({super.key, required this.onTap, required this.color, required this.text, required this.icon,});

  final VoidCallback onTap;
  final Color color;
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              text,
            ),
          ],
        ),
      ),
    );
  }
}
