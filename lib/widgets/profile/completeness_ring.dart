import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_radius.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';
import '../../utils/profile_helpers.dart';

/// US-018: the big avatar with a ring that shows how complete the profile is.
/// At 7 of 7 the ring goes and a small Complete badge shows instead.
/// [completeness] is null while the profile loads: then only the avatar shows.
class CompletenessRing extends StatelessWidget {
  static const double avatarRadius = 48;

  /// The gap in the page's background colour around the avatar.
  static const double borderWidth = 3;
  static const double _stroke = 4;

  /// The avatar, the gap, the ring and a second gap outside it.
  static const double size = (avatarRadius + borderWidth + _stroke + borderWidth) * 2;

  final ProfileCompleteness? completeness;
  final Widget avatar;

  const CompletenessRing({super.key, required this.completeness, required this.avatar});

  @override
  Widget build(BuildContext context) {
    final c = completeness;
    final showRing = c != null && !c.isComplete;
    final disc = showRing ? size : (avatarRadius + borderWidth) * 2;
    return Semantics(
      container: true,
      image: true,
      label: c == null ? null : AppStrings.profileCompleteOf(c.count, c.total),
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: disc,
              height: disc,
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.background),
            ),
            if (showRing)
              Positioned.fill(
                child: CustomPaint(
                  painter: _RingPainter(
                    fraction: c.count / c.total,
                    color: AppColors.tape,
                    track: AppColors.textSecondary.withValues(alpha: 0.22),
                    stroke: _stroke,
                    inset: borderWidth,
                  ),
                ),
              ),
            avatar,
            if (c != null && c.isComplete)
              const Positioned(left: 8, right: 8, bottom: 0, child: Center(child: _CompleteBadge())),
          ],
        ),
      ),
    );
  }
}

/// Two arcs: O(1) to paint.
class _RingPainter extends CustomPainter {
  final double fraction;
  final Color color;
  final Color track;
  final double stroke;
  final double inset;

  const _RingPainter({
    required this.fraction,
    required this.color,
    required this.track,
    required this.stroke,
    required this.inset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(inset + stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    // Starts at the top and goes clockwise.
    if (fraction > 0) canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * fraction, false, paint..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction || old.color != color || old.track != track;
}

/// The same colours in both modes, so it can be const.
class _CompleteBadge extends StatelessWidget {
  const _CompleteBadge();

  @override
  Widget build(BuildContext context) {
    // Scales down rather than growing past the avatar with big text.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: const BoxDecoration(color: AppColors.tape, borderRadius: AppRadius.pill),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check, size: 14, color: AppColors.brandNavy),
            const SizedBox(width: 3),
            Text(AppStrings.profileComplete,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
          ],
        ),
      ),
    );
  }
}

/// US-018: opens the profile checklist. Returns the missing item that was
/// tapped, or null when the sheet was closed.
Future<ProfileCheck?> showCompletenessSheet(BuildContext context, ProfileCompleteness completeness) {
  return showModalBottomSheet<ProfileCheck>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _CompletenessSheet(completeness: completeness),
  );
}

class _CompletenessSheet extends StatelessWidget {
  final ProfileCompleteness completeness;

  const _CompletenessSheet({required this.completeness});

  static (IconData, String) _look(ProfileCheck check) => switch (check) {
        ProfileCheck.photo => (Icons.photo_camera_outlined, AppStrings.checkPhoto),
        ProfileCheck.email => (Icons.mark_email_unread_outlined, AppStrings.email),
        ProfileCheck.height => (Icons.height, AppStrings.height),
        ProfileCheck.measurements => (Icons.accessibility_new, AppStrings.checkMeasurements),
        ProfileCheck.fit => (Icons.straighten, AppStrings.checkFit),
        ProfileCheck.styles => (Icons.style_outlined, AppStrings.yourStyle),
        ProfileCheck.brands => (Icons.local_offer_outlined, AppStrings.checkBrands),
      };

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppStrings.finishProfile, style: type.titleLarge),
          AppSpacing.gapXxs,
          Text(AppStrings.finishProfileHelp, style: type.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          AppSpacing.gapXs,
          for (final check in ProfileCheck.values) _row(context, check), // 7 rows: O(1)
        ],
      ),
    );
  }

  Widget _row(BuildContext context, ProfileCheck check) {
    final (icon, label) = _look(check);
    final done = completeness.done.contains(check);
    // Verifying happens in the inbox, so that button sends the email again.
    final isEmail = check == ProfileCheck.email;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textSecondary),
          AppSpacing.gapSm,
          Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyLarge)),
          AppSpacing.gapXs,
          if (done)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Icon(Icons.check_circle, color: AppColors.success, semanticLabel: AppStrings.done),
            )
          else
            Flexible(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(check),
                child: Text(
                  isEmail ? AppStrings.resendEmail : AppStrings.add,
                  textAlign: TextAlign.end,
                  semanticsLabel: isEmail ? null : AppStrings.addItem(label),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
