import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class FsAvatar extends StatelessWidget {
  final String name;
  final double radius;

  const FsAvatar({super.key, required this.name, this.radius = 20.0});

  /// Initials from the words of the name that start with a letter, so decorations such as
  /// "(Admin)" or numbers do not end up in the avatar: "Rohan Deshmukh (Admin)" -> "RD".
  static String initials(String input) {
    final words = input
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && RegExp(r'^\p{L}', unicode: true).hasMatch(w))
        .toList();
    if (words.isEmpty) return 'U';
    if (words.length == 1) return words.first.characters.first.toUpperCase();
    return '${words.first.characters.first}${words[1].characters.first}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.accentBright,
      child: Text(
        initials(name),
        semanticsLabel: name,
        style: AppTextStyles.titleSmall.copyWith(
          color: AppColors.accentBright,
          fontSize: radius * 0.72,
          letterSpacing: 0.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
