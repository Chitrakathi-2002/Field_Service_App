import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

export '../theme/app_colors.dart' show FsTone;

/// Pill-shaped status label. The tone carries the meaning (success, warning, danger...),
/// so the same status looks the same on every screen.
class FsStatusBadge extends StatelessWidget {
  final String label;
  final FsTone tone;
  final IconData? icon;

  const FsStatusBadge({super.key, required this.label, this.tone = FsTone.neutral, this.icon});

  /// `trial_running` -> `Trial running`.
  static String humanize(String raw) {
    final text = raw.replaceAll('_', ' ').trim();
    if (text.isEmpty) return text;
    if (text.toLowerCase() == 'd2c') return 'D2C';
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.smPlus, vertical: AppSpacing.xs),
      decoration: BoxDecoration(color: tone.background, borderRadius: AppRadius.pillAll),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: tone.foreground),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(label, style: AppTextStyles.badge.copyWith(color: tone.foreground)),
        ],
      ),
    );
  }
}

/// Tinted square holding an icon: list leading, metric tiles, settings rows.
class FsIconBadge extends StatelessWidget {
  final IconData icon;
  final FsTone tone;
  final double size;

  const FsIconBadge({super.key, required this.icon, this.tone = FsTone.brand, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: size >= 40 ? AppRadius.mdAll : AppRadius.smAll,
      ),
      child: Icon(icon, size: size * 0.52, color: tone.foreground),
    );
  }
}
