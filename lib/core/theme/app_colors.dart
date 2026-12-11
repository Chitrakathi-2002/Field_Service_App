import 'package:flutter/material.dart';

/// Color palette used by the Field Sales UI reference.
class AppColors {
  const AppColors._();

  // Field Sales brand colors.
  static const Color primary = Color(0xFF141842);
  static const Color primaryDark = Color(0xFF0A2E42);
  static const Color primaryLight = Color(0xFF184E68);
  static const Color teal = Color(0xFF127C7E);
  static const Color secondary = teal;
  static const Color accent = Color(0xFF0CA678);
  static const Color accentBright = Color(0xFF18B886);
  static const Color accentDark = Color(0xFF098560);
  static const Color accentLight = Color(0xFFE6F7F1);

  // Surfaces
  static const Color background = Color(0xFFFAFAFA);
  static const Color backgroundAlt = Color(0xFFF0F5F7);
  static const Color surface = Colors.white;
  static const Color surfaceAlt = Color(0xFFF7F9FA);

  // Text
  static const Color textPrimary = Color(0xFF141842);
  static const Color textDark = Color(0xFF141842);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textLight = Colors.white;
  static const Color textHint = Color(0xFF9CA3AF);

  // Borders & Greyscale
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderLight = Color(0xFFE5E7EB);
  static const Color grey500 = Color(0xFF6B7280);

  // Semantic Status
  static const Color success = Color(0xFF0CA678);
  static const Color successLight = Color(0xFFE6F7F1);
  static const Color warning = Color(0xFFE5A323);
  static const Color warningLight = Color(0xFFFFF8E6);
  static const Color error = Color(0xFFD64545);
  static const Color errorLight = Color(0xFFFDECEC);
  static const Color info = Color(0xFF127C7E);
  static const Color infoLight = Color(0xFFE6F4F4);

  static const Color shadow = Color(0x0D141842);
  static const Color mintBackground = Color(0xFFEFFAF6);

  // Logo-inspired gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryLight],
  );

  static const LinearGradient growthGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [primary, teal, accent],
  );
}
