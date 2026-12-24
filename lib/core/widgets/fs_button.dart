import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

enum FsButtonType { primary, secondary, danger, onDark }

/// The app's one button. Full width by default (forms, sheets); pass [width] for inline use.
class FsButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final FsButtonType type;
  final IconData? icon;
  final double? width;
  final double height;

  const FsButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.type = FsButtonType.primary,
    this.icon,
    this.width,
    this.height = 48.0,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = onPressed == null || isLoading;

    final (Color background, Color foreground) = switch (type) {
      FsButtonType.primary => (
        isDisabled ? AppColors.accent.withValues(alpha: 0.5) : AppColors.accent,
        AppColors.white,
      ),
      FsButtonType.danger => (
        isDisabled ? AppColors.error.withValues(alpha: 0.5) : AppColors.error,
        AppColors.white,
      ),
      FsButtonType.secondary => (
        AppColors.transparent,
        isDisabled ? AppColors.primary.withValues(alpha: 0.5) : AppColors.primary,
      ),
      FsButtonType.onDark => (
        AppColors.transparent,
        isDisabled ? AppColors.textOnDarkMuted : AppColors.textLight,
      ),
    };

    final Widget child = isLoading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: foreground),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    maxLines: 1,
                    style: AppTextStyles.buttonText.copyWith(color: foreground),
                  ),
                ),
              ),
            ],
          );

    const shape = RoundedRectangleBorder(borderRadius: AppRadius.mdAll);
    final outlined = type == FsButtonType.secondary || type == FsButtonType.onDark;

    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: outlined
          ? OutlinedButton(
              onPressed: isDisabled ? null : onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: foreground,
                side: BorderSide(color: foreground, width: 1.5),
                shape: shape,
              ),
              child: child,
            )
          : ElevatedButton(
              onPressed: isDisabled ? null : onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: background,
                foregroundColor: foreground,
                disabledBackgroundColor: background,
                elevation: 0,
                shape: shape,
              ),
              child: child,
            ),
    );
  }
}
