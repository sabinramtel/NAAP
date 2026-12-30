import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_strings.dart';
import '../../models/avatar.dart';
import '../../utils/avatar_mesh.dart';
import 'avatar_view.dart';

/// US-076: my avatar in a pose I pick, standing, walking or arms raised
/// (AC1), moving smoothly into it in well under a second (AC2). A garment
/// being tried on moves with the body, because it is built into the same
/// mesh (AC3). The pose lives only in this widget, so leaving the screen
/// and coming back starts standing again (AC4).
///
/// During the move the mesh is rebuilt every frame from the blended pose:
/// O(triangles) a frame, about 2,500, a few milliseconds on a 4 GB phone.
class PosedAvatar extends StatefulWidget {
  final AvatarShape shape;
  final Avatar avatar;
  final GarmentLayer? garment;
  final int? garmentColour;
  final Map<String, int>? areaColours;

  /// Drawn on top at the same angle: measurement rings or fit map labels.
  final Widget Function(AvatarMesh mesh, double yaw)? overlay;
  final bool showPosePicker;

  const PosedAvatar({
    super.key,
    required this.shape,
    required this.avatar,
    this.garment,
    this.garmentColour,
    this.areaColours,
    this.overlay,
    this.showPosePicker = true,
  });

  @override
  State<PosedAvatar> createState() => _PosedAvatarState();
}

class _PosedAvatarState extends State<PosedAvatar> with SingleTickerProviderStateMixin {
  PoseName pose = PoseName.standing;
  AvatarPose current = AvatarPose.standing;
  AvatarPose _from = AvatarPose.standing;
  AvatarPose _to = AvatarPose.standing;
  late AvatarMesh mesh = _build(current);

  late final AnimationController _move = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
    ..addListener(() {
      final t = Curves.easeInOutCubic.transform(_move.value);
      setState(() {
        current = AvatarPose.lerp(_from, _to, t);
        mesh = _build(current);
      });
    });

  AvatarMesh _build(AvatarPose p) =>
      AvatarMesh.build(widget.shape, hair: widget.avatar.hair, pose: p, garment: widget.garment);

  @override
  void didUpdateWidget(PosedAvatar old) {
    super.didUpdateWidget(old);
    if (old.shape != widget.shape || old.garment != widget.garment || old.avatar.hair != widget.avatar.hair) {
      mesh = _build(current);
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  void _pick(PoseName next) {
    if (next == pose) return;
    HapticFeedback.selectionClick();
    setState(() => pose = next);
    _from = current;
    _to = next.pose;
    if (MediaQuery.of(context).disableAnimations) {
      setState(() {
        current = _to;
        mesh = _build(current);
      });
      return;
    }
    _move.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final overlay = widget.overlay;
    return Column(
      children: [
        Expanded(
          child: AvatarView(
            mesh: mesh,
            skinColour: widget.avatar.skinColour,
            hairColour: Avatar.hairColour,
            garmentColour: widget.garmentColour,
            areaColours: widget.areaColours,
            overlay: overlay == null ? null : (yaw) => overlay(mesh, yaw),
          ),
        ),
        if (widget.showPosePicker) PosePicker(selected: pose, onChanged: _pick),
      ],
    );
  }
}

/// US-076 AC1: the three poses as a row of buttons, each with an icon and a
/// word, so they read well with a screen reader.
class PosePicker extends StatelessWidget {
  final PoseName selected;
  final ValueChanged<PoseName> onChanged;

  const PosePicker({super.key, required this.selected, required this.onChanged});

  static String label(PoseName p) => switch (p) {
        PoseName.standing => AppStrings.poseStanding,
        PoseName.walking => AppStrings.poseWalking,
        PoseName.armsRaised => AppStrings.poseArmsRaised,
      };

  static IconData icon(PoseName p) => switch (p) {
        PoseName.standing => Icons.accessibility_new,
        PoseName.walking => Icons.directions_walk,
        PoseName.armsRaised => Icons.sports_gymnastics,
      };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Semantics(
        label: AppStrings.pose,
        child: SegmentedButton<PoseName>(
          showSelectedIcon: false,
          segments: [
            for (final p in PoseName.values)
              ButtonSegment<PoseName>(value: p, icon: Icon(icon(p)), label: Text(label(p))),
          ],
          selected: {selected},
          onSelectionChanged: (s) => onChanged(s.first),
        ),
      ),
    );
  }
}
