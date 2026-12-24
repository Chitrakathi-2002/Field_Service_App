import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'fs_badges.dart';

/// A tinted icon with a title and a line of text next to it, without a card of its own. The
/// texts wrap; a list row that cuts them off is an `FsListCard`.
class FsInfoRow extends StatelessWidget {
  final IconData icon;
  final FsTone tone;
  final double iconSize;
  final String title;
  final String? subtitle;
  final TextStyle? subtitleStyle;

  /// Space between the title and the subtitle.
  final double gap;

  /// Whether the icon stays at the top when the text is longer.
  final bool alignTop;
  final Widget? trailing;

  const FsInfoRow({
    super.key,
    required this.icon,
    required this.tone,
    this.iconSize = 40,
    required this.title,
    this.subtitle,
    this.subtitleStyle,
    this.gap = 0,
    this.alignTop = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: alignTop ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        FsIconBadge(icon: icon, tone: tone, size: iconSize),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.titleSmall),
              if (subtitle != null) ...[
                if (gap > 0) SizedBox(height: gap),
                Text(subtitle!, style: subtitleStyle ?? AppTextStyles.bodySecondary),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}
