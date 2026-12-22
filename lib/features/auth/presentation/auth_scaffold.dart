import 'package:flutter/material.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_card.dart';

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
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Image.asset(
                            'assets/images/logo.png',
                            height: 60,
                            semanticLabel: '${AppConfig.appName} logo',
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.location_on_rounded,
                              size: 48,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(AppConfig.appName, style: AppTextStyles.brandTitle),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          style: AppTextStyles.bodySecondary.copyWith(
                            color: AppColors.textOnDarkMuted,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        FsCard(padding: const EdgeInsets.all(24), child: child),
                        if (footer.isNotEmpty) ...[const SizedBox(height: 12), ...footer],
                      ],
                    ),
                  ),
                ),
              ),
              if (showBack)
                Positioned(
                  left: 4,
                  top: 4,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: AppColors.textLight),
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
            ],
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

void showAuthError(BuildContext context, String message) {
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message), backgroundColor: AppColors.error));
}
