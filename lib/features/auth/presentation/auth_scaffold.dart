import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_elevation.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_feedback.dart';

/// Shared brand frame for sign-in, registration and password screens.
class AuthScaffold extends StatelessWidget {
  final String subtitle;
  final Widget child;
  final List<Widget> footer;
  final bool showBack;

  const AuthScaffold({
    super.key,
    required this.subtitle,
    required this.child,
    this.footer = const [],
    this.showBack = false,
  });

  @override
  Widget build(BuildContext context) {
    // White clock and battery icons on the dark background.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.brandSurface,
            gradient: AppColors.primaryGradient,
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.mdPlus),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: AppRadius.xlAll,
                              boxShadow: AppShadows.high,
                            ),
                            child: Image.asset(
                              AppAssets.logo,
                              // Fixed box (logo is 604x727) so layout does not jump on decode.
                              height: 60,
                              width: 50,
                              semanticLabel: '${AppConfig.appName} logo',
                              errorBuilder: (_, _, _) => Icon(
                                Icons.location_on_rounded,
                                size: 48,
                                color: AppColors.accent,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.mdPlus),
                          Text(AppConfig.appName, style: AppTextStyles.brandTitle),
                          const SizedBox(height: AppSpacing.xsPlus),
                          Text(
                            subtitle,
                            style: AppTextStyles.bodySecondary.copyWith(
                              color: AppColors.textOnDarkMuted,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.xxl),
                          FsCard(
                            padding: const EdgeInsets.all(AppSpacing.xxl),
                            shadow: AppShadows.high,
                            border: const Border(),
                            child: child,
                          ),
                          if (footer.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.md),
                            ...footer,
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                if (showBack)
                  Positioned(
                    left: AppSpacing.xs,
                    top: AppSpacing.xs,
                    child: IconButton(
                      icon: Icon(Icons.arrow_back, color: AppColors.textLight),
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A text link styled for the dark auth background.
class AuthLink extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const AuthLink({super.key, required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      child: Text(text, style: AppTextStyles.linkText.copyWith(color: AppColors.accentBright)),
    );
  }
}

void showAuthError(BuildContext context, String message) =>
    showFsSnackBar(context, message, kind: FsSnackKind.error);
