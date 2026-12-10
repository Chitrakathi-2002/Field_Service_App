import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class FsAvatar extends StatelessWidget {
  final String name;
  final double radius;

  const FsAvatar({super.key, required this.name, this.radius = 20.0});

  String _initials(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return 'U';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return parts.first[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary,
      child: Text(
        _initials(name),
        style: TextStyle(
          color: AppColors.accent,
          fontSize: radius * 0.8,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
