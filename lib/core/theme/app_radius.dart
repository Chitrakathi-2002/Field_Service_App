import 'package:flutter/widgets.dart';

/// Corner radii. Four steps only, so every surface of the same kind has the same corners.
///
/// * [sm]   small elements: icon tiles, badges inside lists, nav items
/// * [md]   controls: buttons, inputs, list cards
/// * [lg]   containers: cards, dialogs, sheets, banners
/// * [xl]   hero brand surfaces: logo plates
/// * [pill] chips and status badges
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));

  static const BorderRadius sheetTop = BorderRadius.vertical(top: Radius.circular(lg));
}
