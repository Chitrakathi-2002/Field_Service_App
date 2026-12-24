import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_elevation.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';

/// The one card surface: white, large radius, hairline border, low shadow.
/// Pass [onTap] to make the whole card tappable with a correctly clipped ripple.
class FsCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final BorderRadius borderRadius;

  /// Null means the standard shadow of the card.
  final List<BoxShadow>? shadow;

  /// Null means the standard hairline. For no border pass `const Border()`.
  final Border? border;
  final VoidCallback? onTap;

  const FsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.backgroundColor,
    this.borderRadius = AppRadius.lgAll,
    this.shadow,
    this.border,
    this.onTap,
  });

  /// A flat card without a shadow, for cards inside cards and dense grids.
  const FsCard.flat({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.backgroundColor,
    this.borderRadius = AppRadius.lgAll,
    this.border,
    this.onTap,
  }) : shadow = AppShadows.none;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding ?? EdgeInsets.zero, child: child);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surface,
        borderRadius: borderRadius,
        border: border ?? Border.fromBorderSide(BorderSide(color: AppColors.borderLight)),
        boxShadow: shadow ?? AppShadows.low,
      ),
      child: onTap == null
          ? content
          : Material(
              type: MaterialType.transparency,
              borderRadius: borderRadius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(onTap: onTap, child: content),
            ),
    );
  }
}
