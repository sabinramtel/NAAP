import 'package:flutter/widgets.dart';

/// US-060: the spacing scale. Every gap and padding in the app comes from
/// these steps, so screens line up and a design change touches one file.
class AppSpacing {
  AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;

  /// The side margin of a screen's content.
  static const double screen = lg;

  /// The smallest size anything tappable may have (Material and WCAG).
  static const double minTap = 48;

  /// The usual padding around a screen's content.
  static const EdgeInsets page = EdgeInsets.fromLTRB(screen, xs, screen, xl);

  /// Padding inside a card.
  static const EdgeInsets card = EdgeInsets.all(md);

  /// Gaps as widgets, so a Column reads like the design: `AppSpacing.gapMd`.
  static const SizedBox gapXxs = SizedBox(height: xxs, width: xxs);
  static const SizedBox gapXs = SizedBox(height: xs, width: xs);
  static const SizedBox gapSm = SizedBox(height: sm, width: sm);
  static const SizedBox gapMd = SizedBox(height: md, width: md);
  static const SizedBox gapLg = SizedBox(height: lg, width: lg);
  static const SizedBox gapXl = SizedBox(height: xl, width: xl);
  static const SizedBox gapXxl = SizedBox(height: xxl, width: xxl);
}
