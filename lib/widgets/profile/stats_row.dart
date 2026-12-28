import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_motion.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';
import '../../utils/profile_helpers.dart';
import '../ui/skeleton.dart';

/// One number on the profile.
class ProfileStat {
  final int count;
  final String label;

  /// Adds "+" when the real number may be bigger than [count].
  final bool more;
  final VoidCallback? onTap;

  const ProfileStat({required this.count, required this.label, this.more = false, this.onTap});
}

/// US-018: three big centred numbers, like TikTok. [stats] is null while
/// loading, which shows grey blocks of the same size.
class StatsRow extends StatelessWidget {
  final List<ProfileStat>? stats;

  const StatsRow({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    final list = stats;
    if (list == null) {
      return const Skeleton(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [_StatShape(), _StatShape(), _StatShape()],
        ),
      );
    }
    // Three stats: O(1).
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [for (final s in list) Expanded(key: ValueKey(s.label), child: _Stat(stat: s))],
    );
  }
}

class _StatShape extends StatelessWidget {
  const _StatShape();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 56,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SkeletonBlock(width: 36, height: 22),
          AppSpacing.gapXs,
          SkeletonBlock(width: 60, height: 12),
        ],
      ),
    );
  }
}

/// The whole column is one tap target, at least 48 px tall, and a screen
/// reader hears it as one item with the full number.
class _Stat extends StatelessWidget {
  final ProfileStat stat;

  const _Stat({required this.stat});

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final tap = stat.onTap;
    final onTap = tap == null
        ? null
        : () {
            HapticFeedback.selectionClick();
            tap();
          };
    return Semantics(
      label: AppStrings.profileStat(stat.count, stat.label),
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxs),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(fit: BoxFit.scaleDown, child: _CountUp(count: stat.count, more: stat.more)),
                // Shrinks instead of breaking a word in two when the text is big.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    stat.label,
                    maxLines: 1,
                    style: type.bodySmall?.copyWith(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Counts up from 0 the first time it shows. After that a new number (a
/// follow, say) shows at once. No animation when the phone asks for fewer.
class _CountUp extends StatefulWidget {
  final int count;
  final bool more;

  const _CountUp({required this.count, required this.more});

  @override
  State<_CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<_CountUp> {
  static const Duration _duration = Duration(milliseconds: 600);
  bool done = false;

  Widget _text(int n) => Text(
        '${ProfileHelpers.compactCount(n)}${widget.more ? '+' : ''}',
        maxLines: 1,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
      );

  @override
  Widget build(BuildContext context) {
    if (done || AppMotion.reduced(context)) return _text(widget.count);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: widget.count.toDouble()),
      duration: _duration,
      curve: AppMotion.enter,
      onEnd: () => setState(() => done = true),
      builder: (_, value, __) => _text(value.round()),
    );
  }
}
