import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

enum FsButtonType { primary, secondary, danger }

class FsButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final FsButtonType type;
  final IconData? icon;
  final IconData? trailingIcon;
  final double? width;
  final double height;

  const FsButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.type = FsButtonType.primary,
    this.icon,
    this.trailingIcon,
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
        backgroundColor = AppColors.accent;
        foregroundColor = Colors.white;
      case FsButtonType.secondary:
        backgroundColor = Colors.transparent;
        foregroundColor = isDisabled
            ? AppColors.primary.withValues(alpha: 0.5)
            : AppColors.primary;
      case FsButtonType.danger:
        backgroundColor = isDisabled
            ? AppColors.error.withValues(alpha: 0.5)
            : AppColors.error;
        foregroundColor = Colors.white;
    }

    final Widget child = isLoading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: foregroundColor,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: foregroundColor),
                const SizedBox(width: 8),
              ],
              Text(
                text,
                style: AppTextStyles.buttonText.copyWith(
                  color: foregroundColor,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 6),
                Icon(trailingIcon, size: 22, color: foregroundColor),
              ],
            ],
          );

    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: type == FsButtonType.primary
              ? LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: isDisabled
                      ? [
                          AppColors.primaryLight.withValues(alpha: 0.55),
                          AppColors.accent.withValues(alpha: 0.55),
                        ]
                      : const [
                          AppColors.primaryDark,
                          AppColors.teal,
                          AppColors.accent,
                        ],
                )
              : null,
          color: type == FsButtonType.danger ? backgroundColor : null,
          borderRadius: BorderRadius.circular(14),
          boxShadow: type == FsButtonType.primary && !isDisabled
              ? [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: type == FsButtonType.secondary
            ? OutlinedButton(
                onPressed: isDisabled ? null : onPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: foregroundColor,
                  side: BorderSide(color: foregroundColor, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: child,
              )
            : ElevatedButton(
                onPressed: isDisabled ? null : onPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: type == FsButtonType.primary
                      ? Colors.transparent
                      : backgroundColor,
                  foregroundColor: foregroundColor,
                  disabledBackgroundColor: type == FsButtonType.primary
                      ? Colors.transparent
                      : backgroundColor,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: child,
              ),
      ),
    );
  }
}
