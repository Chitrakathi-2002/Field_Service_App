import 'package:flutter/widgets.dart';

/// Animation durations and curves. [of] collapses every duration to zero when the user has
/// asked the OS to remove animations, so no widget has to check that itself.
class AppMotion {
  final Duration fast;
  final Duration medium;
  final Duration slow;

  const AppMotion._(this.fast, this.medium, this.slow);

  static const AppMotion standard = AppMotion._(
    Duration(milliseconds: 150),
    Duration(milliseconds: 250),
    Duration(milliseconds: 400),
  );

  static const AppMotion reduced = AppMotion._(Duration.zero, Duration.zero, Duration.zero);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve emphasis = Curves.easeInOutCubic;

  static bool reducedMotion(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static AppMotion of(BuildContext context) => reducedMotion(context) ? reduced : standard;
}
