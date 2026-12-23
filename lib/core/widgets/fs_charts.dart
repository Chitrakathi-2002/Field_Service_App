import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Lightweight charts built from plain widgets (no charting dependency). Each has a text
/// alternative through [Semantics] so screen readers get the numbers.

class FsBarDatum {
  final String label;
  final double value;
  final FsTone tone;

  /// Drawn hatched/lighter: e.g. the current, still-running period.
  final bool partial;

  const FsBarDatum(this.label, this.value, {this.tone = FsTone.teal, this.partial = false});
}

/// Vertical bars with a value label on top and the category underneath.
class FsColumnChart extends StatelessWidget {
  final List<FsBarDatum> data;
  final String Function(double value) format;
  final double height;

  const FsColumnChart({super.key, required this.data, required this.format, this.height = 180});

  @override
  Widget build(BuildContext context) {
    final maxValue = data.fold<double>(0, (m, d) => d.value > m ? d.value : m);
    return Semantics(
      label: data.map((d) => '${d.label}: ${format(d.value)}').join(', '),
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final d in data)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      FittedBox(
                        child: Text(format(d.value), style: AppTextStyles.caption),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Flexible(
                        child: FractionallySizedBox(
                          heightFactor: maxValue <= 0 ? 0.02 : (d.value / maxValue).clamp(0.02, 1),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: d.partial
                                  ? d.tone.foreground.withValues(alpha: 0.45)
                                  : d.tone.foreground,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(AppRadius.sm),
                              ),
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        d.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal bars: label on the left, bar, value on the right. Good for rankings and funnels.
class FsBarList extends StatelessWidget {
  final List<FsBarDatum> data;
  final String Function(double value) format;
  final double labelWidth;

  const FsBarList({
    super.key,
    required this.data,
    required this.format,
    this.labelWidth = 110,
  });

  @override
  Widget build(BuildContext context) {
    final maxValue = data.fold<double>(0, (m, d) => d.value > m ? d.value : m);
    return Column(
      children: [
        for (final d in data)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Semantics(
              label: '${d.label}: ${format(d.value)}',
              excludeSemantics: true,
              child: Row(
                children: [
                  SizedBox(
                    width: labelWidth,
                    child: Text(
                      d.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySecondary,
                    ),
                  ),
                  Expanded(
                    child: FsProgressBar(
                      value: maxValue <= 0 ? 0 : d.value / maxValue,
                      tone: d.tone,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SizedBox(
                    width: 84,
                    child: Text(
                      format(d.value),
                      textAlign: TextAlign.end,
                      style: AppTextStyles.label,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A rounded progress bar with an optional tick (e.g. "expected by today").
class FsProgressBar extends StatelessWidget {
  /// 0..1 (values above 1 are drawn full).
  final double value;
  final double? marker;
  final FsTone tone;
  final double height;

  const FsProgressBar({
    super.key,
    required this.value,
    this.marker,
    this.tone = FsTone.teal,
    this.height = 10,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        return SizedBox(
          height: height + 6,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: height,
                decoration: BoxDecoration(
                  color: tone.background,
                  borderRadius: AppRadius.pillAll,
                ),
              ),
              Container(
                height: height,
                width: width * value.clamp(0, 1),
                decoration: BoxDecoration(
                  color: tone.foreground,
                  borderRadius: AppRadius.pillAll,
                ),
              ),
              if (marker != null)
                Positioned(
                  left: (width * marker!.clamp(0, 1)) - 1,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 2, color: AppColors.textPrimary),
                ),
            ],
          ),
        );
      },
    );
  }
}
