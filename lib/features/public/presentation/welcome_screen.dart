import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../routing/app_routes.dart';

/// Public home for signed-out visitors: what the product does, and the way in.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const _benefits = [
    (
      icon: Icons.verified_outlined,
      title: 'Verified field visits',
      body: 'Check in at customer sites with location and time on record.',
    ),
    (
      icon: Icons.filter_alt_outlined,
      title: 'Pipeline visibility',
      body: 'Every lead and follow-up in one place, from first call to conversion.',
    ),
    (
      icon: Icons.insights_outlined,
      title: 'Team performance',
      body: 'Supervisors and administrators see targets and activity as it happens.',
    ),
  ];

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
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 92,
                          height: 92,
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceOnDark,
                            borderRadius: AppRadius.xlAll,
                            border: Border.all(color: AppColors.borderOnDark),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.accentTint18,
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Image.asset(
                            AppAssets.logoMark,
                            fit: BoxFit.contain,
                            semanticLabel: '${AppConfig.appName} logo',
                            errorBuilder: (_, _, _) => Icon(
                              Icons.location_on_rounded,
                              size: 56,
                              color: AppColors.accentBright,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        AppConfig.appName,
                        style: AppTextStyles.brandTitle,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Field sales and workforce management for teams on the move.',
                        style: AppTextStyles.body.copyWith(color: AppColors.textOnDarkMuted),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xxl + 4),
                      for (final b in _benefits) ...[
                        _BenefitTile(icon: b.icon, title: b.title, body: b.body),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      FsButton(text: 'SIGN IN', onPressed: () => context.go(AppRoutes.login)),
                      const SizedBox(height: AppSpacing.md),
                      FsButton(
                        text: 'REQUEST ACCESS',
                        type: FsButtonType.onDark,
                        onPressed: () => context.push(AppRoutes.register),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BenefitTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _BenefitTile({required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceOnDark,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.borderOnDark),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.accentBright, size: 26),
          const SizedBox(width: AppSpacing.mdPlus),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.titleSmall.copyWith(color: AppColors.textLight)),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  body,
                  style: AppTextStyles.bodySecondary.copyWith(color: AppColors.textOnDarkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
