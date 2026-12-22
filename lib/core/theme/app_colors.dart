import 'package:flutter/material.dart';

/// Color palette derived directly from the FIELD SERVICE logo:
/// Deep Navy (#0E214D) -> Ocean Teal (#0F6270) -> Emerald Growth (#08A878).
class AppColors {
  const AppColors._();

  // Brand Colors (Logo-Matched)
  static const Color primary = Color(0xFF0E214D); // Deep Navy (bottom-right pin)
  static const Color primaryDark = Color(0xFF081533); // Midnight Navy (AppBar / Drawer header)
  static const Color primaryLight = Color(0xFF1A3A73);
  static const Color teal = Color(0xFF0F6270); // Ocean Teal (mid gradient)
  static const Color secondary = Color(0xFF0F6270);
  static const Color accent = Color(0xFF08A878); // Emerald Green (growth arrow & top arc)
  static const Color accentBright = Color(0xFF0FC283);
  static const Color accentDark = Color(0xFF06825D);
  static const Color accentLight = Color(0xFFE6F7F1);

  // Surfaces
  static const Color background = Color(0xFFF4F8FA);
  static const Color backgroundAlt = Color(0xFFEAF2F5);
  static const Color surface = Colors.white;
  static const Color surfaceAlt = Color(0xFFF8FAFC);

  // Text
  static const Color textPrimary = Color(0xFF0E214D);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textLight = Colors.white;
  static const Color textHint = Color(0xFF94A3B8);
  static const Color textOnDarkMuted = Color(0xB3FFFFFF); // 70% white on navy surfaces

  // Borders & Greyscale
  static const Color border = Color(0xFFCBD5E1);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color grey500 = Color(0xFF64748B);

  // Semantic Status
  static const Color success = Color(0xFF08A878);
  static const Color successLight = Color(0xFFE6F7F1);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFDC2626);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF0284C7);
  static const Color infoLight = Color(0xFFE0F2FE);

  static const Color shadow = Color(0x0D0E214D);

  // Translucent layers used on the navy brand gradient (welcome, auth screens)
  static const Color surfaceOnDark = Color(0x14FFFFFF); // 8% white
  static const Color borderOnDark = Color(0x29FFFFFF); // 16% white

  // Logo-inspired gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDark, primary, teal],
  );

  static const LinearGradient growthGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [primary, teal, accent],
  );
}
