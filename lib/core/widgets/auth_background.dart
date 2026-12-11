import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class AuthBackground extends StatelessWidget {
  final Widget child;

  const AuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.mintBackground,
                Colors.white,
                AppColors.mintBackground,
              ],
            ),
          ),
        ),
        const IgnorePointer(child: CustomPaint(painter: _MintWavePainter())),
        child,
      ],
    );
  }
}

class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/field_sales_icon.png',
          height: 100,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Icon(
            Icons.location_on_rounded,
            size: 84,
            color: AppColors.accent,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'FIELD SALES',
          style: AppTextStyles.brandTitle.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Visit Management & CRM',
          style: AppTextStyles.bodySecondary.copyWith(fontSize: 14),
        ),
      ],
    );
  }
}

class _MintWavePainter extends CustomPainter {
  const _MintWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final topPaint = Paint()
      ..color = AppColors.accentBright.withValues(alpha: 0.07);
    final topPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.13)
      ..quadraticBezierTo(
        size.width * 0.48,
        size.height * 0.22,
        0,
        size.height * 0.12,
      )
      ..close();
    canvas.drawPath(topPath, topPaint);

    final backPaint = Paint()
      ..shader =
          LinearGradient(
            colors: [
              AppColors.accentBright.withValues(alpha: 0.18),
              AppColors.teal.withValues(alpha: 0.24),
            ],
          ).createShader(
            Rect.fromLTWH(
              0,
              size.height * 0.82,
              size.width,
              size.height * 0.18,
            ),
          );
    final backPath = Path()
      ..moveTo(0, size.height * 0.9)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.82,
        size.width * 0.72,
        size.height * 0.89,
      )
      ..quadraticBezierTo(
        size.width * 0.9,
        size.height * 0.92,
        size.width,
        size.height * 0.86,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(backPath, backPaint);

    final frontPaint = Paint()
      ..shader =
          const LinearGradient(
            colors: [AppColors.teal, AppColors.primaryDark],
          ).createShader(
            Rect.fromLTWH(0, size.height * 0.9, size.width, size.height * 0.1),
          );
    final frontPath = Path()
      ..moveTo(0, size.height * 0.95)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.89,
        size.width,
        size.height * 0.94,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(frontPath, frontPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
