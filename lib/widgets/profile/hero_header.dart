import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';
import '../../utils/profile_helpers.dart';
import '../profile_avatar.dart';
import '../ui/entrance.dart';
import 'completeness_ring.dart';

/// US-018: the top of the Fit Profile. Open, it is a brand gradient with
/// measuring tape ticks and the big avatar over its bottom edge. Scrolled
/// away, it is a normal bar with a small avatar, the name and the menu.
///
/// The avatars are built once here and only faded while scrolling, so a
/// scroll frame never touches the photo file.
class HeroHeader extends StatelessWidget {
  static const double expandedHeight = 300;

  final String name;
  final String? photoPath;

  /// Null while the profile loads.
  final ProfileCompleteness? completeness;
  final VoidCallback onSettings;

  const HeroHeader({
    super.key,
    required this.name,
    required this.photoPath,
    required this.completeness,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: expandedHeight,
      automaticallyImplyLeading: false,
      centerTitle: false,
      titleSpacing: AppSpacing.md,
      backgroundColor: AppColors.brandNavy,
      foregroundColor: AppColors.onBrand,
      // The banner is dark in both modes, so the phone's clock and battery are white.
      systemOverlayStyle: SystemUiOverlayStyle.light,
      title: _FadeWithHero(
        whenCollapsed: true,
        child: Row(
          children: [
            ProfileAvatar(name: name, photoPath: photoPath, radius: 14),
            AppSpacing.gapXs,
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.onBrand),
              ),
            ),
          ],
        ),
      ),
      actions: [
        // The tooltip is also what screen readers say for this button.
        IconButton(icon: const Icon(Icons.menu), tooltip: AppStrings.settings, onPressed: onSettings),
      ],
      flexibleSpace: _HeroSpace(
        avatar: Entrance(
          offset: 12,
          duration: const Duration(milliseconds: 300),
          child: CompletenessRing(
            completeness: completeness,
            avatar: ProfileAvatar(name: name, photoPath: photoPath, radius: CompletenessRing.avatarRadius),
          ),
        ),
      ),
    );
  }
}

/// How open the header is: 1 at the top, 0 once collapsed. SliverAppBar
/// shares its size through FlexibleSpaceBarSettings on every scroll. O(1).
double _openness(BuildContext context) {
  final s = context.dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
  if (s == null || s.maxExtent <= s.minExtent) return 1;
  return ((s.currentExtent - s.minExtent) / (s.maxExtent - s.minExtent)).clamp(0.0, 1.0);
}

/// Fades [child] with the scroll: in as the header closes, or out with it.
class _FadeWithHero extends StatelessWidget {
  final bool whenCollapsed;
  final Widget child;

  const _FadeWithHero({required this.whenCollapsed, required this.child});

  @override
  Widget build(BuildContext context) {
    final open = _openness(context);
    final opacity = (whenCollapsed ? 1 - open / 0.3 : (open - 0.3) / 0.4).clamp(0.0, 1.0);
    return ExcludeSemantics(excluding: opacity < 0.5, child: Opacity(opacity: opacity, child: child));
  }
}

class _HeroSpace extends StatelessWidget {
  final Widget avatar;

  const _HeroSpace({required this.avatar});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // The strip of page colour under the banner shrinks to nothing as
          // the header closes, so the closed bar is all banner.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: CompletenessRing.size / 2 * _openness(context),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: dark
                      ? [AppColors.card, AppColors.blueSoft]
                      : const [AppColors.brandNavy, AppColors.brandBlue],
                ),
              ),
              child: CustomPaint(painter: TapeTicksPainter(AppColors.tape.withValues(alpha: 0.35))),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: _FadeWithHero(whenCollapsed: false, child: avatar),
          ),
        ],
      ),
    );
  }
}

/// Measuring tape ticks along the bottom edge: a short line every 8 px, a
/// longer one every 5th and the longest every 10th. O(width / 8) per paint.
class TapeTicksPainter extends CustomPainter {
  final Color color;

  const TapeTicksPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var i = 0; i * 8 <= size.width; i++) {
      final length = i % 10 == 0 ? 22.0 : (i % 5 == 0 ? 15.0 : 8.0);
      canvas.drawLine(Offset(i * 8, size.height), Offset(i * 8, size.height - length), paint);
    }
  }

  @override
  bool shouldRepaint(TapeTicksPainter old) => old.color != color;
}
