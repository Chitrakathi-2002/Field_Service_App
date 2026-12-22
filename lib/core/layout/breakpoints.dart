import 'package:flutter/widgets.dart';

/// Window size classes (Material 3 guidance), used for navigation and grid density.
///
/// * compact  (< 600)   phones: bottom navigation bar + drawer
/// * medium   (600-1023) tablets: collapsed navigation rail, no bottom bar
/// * expanded (>= 1024) desktop / large tablets landscape: full sidebar, no bottom bar
enum ScreenSize {
  compact,
  medium,
  expanded;

  static const double mediumMin = 600;
  static const double expandedMin = 1024;

  static ScreenSize fromWidth(double width) {
    if (width >= expandedMin) return ScreenSize.expanded;
    if (width >= mediumMin) return ScreenSize.medium;
    return ScreenSize.compact;
  }

  static ScreenSize of(BuildContext context) => fromWidth(MediaQuery.sizeOf(context).width);

  bool get isCompact => this == ScreenSize.compact;
  bool get isExpanded => this == ScreenSize.expanded;

  /// Outer page padding: tighter on phones.
  double get pagePadding => switch (this) {
    ScreenSize.compact => 16,
    ScreenSize.medium => 20,
    ScreenSize.expanded => 28,
  };
}

/// Content widths. Screens centre their content and never stretch it across a wide monitor.
abstract final class ContentWidth {
  static const double dashboard = 1240;
  static const double list = 1040;
  static const double form = 720;
}

/// Centres [child] and caps its width. Use inside scrolling bodies.
class MaxWidth extends StatelessWidget {
  final double maxWidth;
  final Widget child;

  const MaxWidth({super.key, required this.maxWidth, required this.child});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
