import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

enum FsButtonType { primary, secondary, danger, onDark }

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

    final Color backgroundColor;
    final Color foregroundColor;

    switch (type) {
      case FsButtonType.primary:
        backgroundColor = isDisabled ? AppColors.accent.withValues(alpha: 0.5) : AppColors.accent;
        foregroundColor = Colors.white;
      case FsButtonType.secondary:
        backgroundColor = Colors.transparent;
        foregroundColor = isDisabled ? AppColors.primary.withValues(alpha: 0.5) : AppColors.primary;
      case FsButtonType.onDark:
        backgroundColor = Colors.transparent;
        foregroundColor = isDisabled ? AppColors.textOnDarkMuted : AppColors.textLight;
      case FsButtonType.danger:
        backgroundColor = isDisabled ? AppColors.error.withValues(alpha: 0.5) : AppColors.error;
        foregroundColor = Colors.white;
    }

    final Widget child = isLoading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: foregroundColor),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: foregroundColor),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    maxLines: 1,
                    style: AppTextStyles.buttonText.copyWith(color: foregroundColor),
                  ),
                ),
              ),
            ],
          );

    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: type == FsButtonType.secondary || type == FsButtonType.onDark
          ? OutlinedButton(
              onPressed: isDisabled ? null : onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: foregroundColor,
                side: BorderSide(color: foregroundColor, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: child,
            )
          : ElevatedButton(
              onPressed: isDisabled ? null : onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: backgroundColor,
                foregroundColor: foregroundColor,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: child,
            ),
    );
  }
}
