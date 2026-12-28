import 'package:flutter/widgets.dart';

/// US-060: corner rounding. Cards are 16, sheets 24 at the top, and chips
/// and buttons are fully rounded (a stadium shape).
class AppRadius {
  AppRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double card = 16;
  static const double sheet = 24;

  /// Big enough that any chip or button becomes a pill.
  static const double full = 999;

  static const BorderRadius cardAll = BorderRadius.all(Radius.circular(card));
  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius pill = BorderRadius.all(Radius.circular(full));
  static const BorderRadius sheetTop = BorderRadius.vertical(top: Radius.circular(sheet));
}
