import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'fs_badges.dart';
import 'fs_card.dart';
import 'fs_state_views.dart';

/// A single KPI: icon, value and label. Values always come from the API; this widget never
/// computes or invents a number.
class FsStatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final FsTone tone;

  const FsStatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.tone = FsTone.brand,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: FsCard(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.mdPlus, vertical: AppSpacing.md),
        child: Row(
          children: [
            FsIconBadge(icon: icon, tone: tone, size: 42),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Long values (a region name) shrink instead of being cut off.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value, maxLines: 1, style: AppTextStyles.metric),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: AppTextStyles.caption.copyWith(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Placeholder with the same footprint as [FsStatTile].
class FsStatTileSkeleton extends StatelessWidget {
  const FsStatTileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const FsCard.flat(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.mdPlus, vertical: AppSpacing.md),
      child: Row(
        children: [
          FsSkeletonBox(width: 42, height: 42),
          SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FsSkeletonBox(width: 48, height: 16),
                SizedBox(height: AppSpacing.sm),
                FsSkeletonBox(width: 88, height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown on brand surfaces where text sits on the growth gradient.
class FsOnDarkChip extends StatelessWidget {
  final String text;
  final bool solid;

  const FsOnDarkChip(this.text, {super.key, this.solid = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.smPlus, vertical: 3),
      decoration: BoxDecoration(
        color: solid ? AppColors.chipOnDark : AppColors.chipOnDarkShade,
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(text, style: AppTextStyles.badge.copyWith(color: AppColors.textLight)),
    );
  }
}
