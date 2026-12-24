import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icon_size.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'fs_card.dart';

/// The standard row in every list: leading visual, title, up to three lines of detail and a
/// trailing badge, amount or action. Optional [footer] holds row actions (approve, reject).
class FsListCard extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final String? detail;
  final Widget? trailing;
  final Widget? footer;
  final VoidCallback? onTap;

  const FsListCard({
    super.key,
    required this.title,
    this.leading,
    this.subtitle,
    this.detail,
    this.trailing,
    this.footer,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FsCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.mdPlus),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: AppSpacing.md)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleSmall,
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySecondary,
                      ),
                    ],
                    if (detail != null && detail!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        detail!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: AppSpacing.md), trailing!],
              if (onTap != null && trailing == null)
                const Icon(Icons.chevron_right, color: AppColors.textHint, size: AppIconSize.md),
            ],
          ),
          if (footer != null) ...[const SizedBox(height: AppSpacing.md), footer!],
        ],
      ),
    );
  }
}
