import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';
import '../../models/family_member.dart';
import '../profile_avatar.dart';

/// US-018 and US-043: who the app is shopping for, as a row of round avatars
/// like Netflix profiles. Me comes first, then the family, then Add.
/// With no family it is only a small "Add family" button.
class FamilySwitcher extends StatelessWidget {
  final String myName;
  final String? myPhotoPath;
  final List<FamilyMember> members;

  /// The chosen member's id, or null for me.
  final String? activeId;
  final ValueChanged<String?> onChoose;
  final VoidCallback onAdd;

  const FamilySwitcher({
    super.key,
    required this.myName,
    required this.myPhotoPath,
    required this.members,
    required this.activeId,
    required this.onChoose,
    required this.onAdd,
  });

  void _choose(String? id) {
    if (id == activeId) return;
    HapticFeedback.selectionClick();
    onChoose(id);
  }

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) {
      return Center(
        child: TextButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add, size: 18),
          label: Text(AppStrings.addFamily),
        ),
      );
    }
    return Column(
      children: [
        Text(AppStrings.shoppingFor, style: Theme.of(context).textTheme.bodySmall),
        AppSpacing.gapXxs,
        // A family is a handful of people, so the row is built at once: O(members).
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Person(
                name: myName,
                label: AppStrings.me,
                photoPath: myPhotoPath,
                active: activeId == null,
                onTap: () => _choose(null),
              ),
              for (final m in members)
                _Person(
                  key: ValueKey(m.id),
                  name: m.name,
                  label: m.name,
                  active: activeId == m.id,
                  onTap: () => _choose(m.id),
                ),
              _AddPerson(onTap: onAdd),
            ],
          ),
        ),
      ],
    );
  }
}

/// The space for one person: well over 48 px to tap, and wider with big text.
class _Slot extends StatelessWidget {
  final Widget circle;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _Slot({required this.circle, required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.sm),
      child: SizedBox(
        width: MediaQuery.textScalerOf(context).scale(68).clamp(68, 110),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxs),
          child: Column(
            children: [
              circle,
              AppSpacing.gapXxs,
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: active
                    ? type.bodySmall?.copyWith(color: AppColors.blue, fontWeight: FontWeight.w700)
                    : type.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Person extends StatelessWidget {
  final String name;
  final String label;
  final String? photoPath;
  final bool active;
  final VoidCallback onTap;

  const _Person({
    super.key,
    required this.name,
    required this.label,
    this.photoPath,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: active ? AppStrings.shoppingForName(label) : AppStrings.shopForName(label),
      onTap: onTap,
      excludeSemantics: true,
      child: _Slot(
        label: label,
        active: active,
        onTap: onTap,
        circle: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            // A see-through ring when not chosen, so nothing moves on a switch.
            border: Border.all(color: AppColors.blue.withValues(alpha: active ? 1 : 0), width: 2.5),
          ),
          child: ProfileAvatar(name: name, photoPath: photoPath, radius: 21),
        ),
      ),
    );
  }
}

class _AddPerson extends StatelessWidget {
  final VoidCallback onTap;

  const _AddPerson({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppStrings.addPerson,
      onTap: onTap,
      excludeSemantics: true,
      child: _Slot(
        label: AppStrings.add,
        active: false,
        onTap: onTap,
        circle: CustomPaint(
          painter: _DashedCirclePainter(AppColors.textSecondary),
          child: SizedBox.square(dimension: 51, child: Icon(Icons.add, color: AppColors.textSecondary)),
        ),
      ),
    );
  }
}

/// A dashed circle. 16 short arcs: O(1).
class _DashedCirclePainter extends CustomPainter {
  final Color color;

  const _DashedCirclePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    const dashes = 16;
    const step = math.pi * 2 / dashes;
    final rect = (Offset.zero & size).deflate(3);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * step, step * 0.6, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) => old.color != color;
}
