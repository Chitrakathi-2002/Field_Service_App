import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icon_size.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'fs_loader.dart';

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

  /// Space inside the button. Less than the default keeps the text full size in a narrow [width].
  final EdgeInsetsGeometry? padding;

  const FsButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.type = FsButtonType.primary,
    this.icon,
    this.width,
    this.height = 48.0,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = onPressed == null || isLoading;

    final (Color background, Color foreground) = switch (type) {
      FsButtonType.primary => (
        isDisabled ? AppColors.accentDisabled : AppColors.accent,
        AppColors.white,
      ),
      FsButtonType.danger => (
        isDisabled ? AppColors.errorDisabled : AppColors.error,
        AppColors.white,
      ),
      FsButtonType.secondary => (
        AppColors.transparent,
        isDisabled ? AppColors.primaryDisabled : AppColors.primary,
      ),
      FsButtonType.onDark => (
        AppColors.transparent,
        isDisabled ? AppColors.textOnDarkMuted : AppColors.textLight,
      ),
    };

    final Widget child = isLoading
        ? FsButtonLoader(size: 20, color: foreground)
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: AppIconSize.sm, color: foreground),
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
                padding: padding,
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
                padding: padding,
              ),
              child: child,
            ),
    );
  }
}
