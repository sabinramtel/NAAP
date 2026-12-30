import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../services/theme_controller.dart';
import '../../utils/avatar_mesh.dart';
import '../../utils/avatar_renderer.dart';
import 'studio_backdrop.dart';

/// US-070: the 3D avatar, turned by dragging left or right. A drag keeps a
/// little momentum and then stays at that angle (AC2), and a double-tap
/// faces it forward again (AC3). Turn left and Turn right buttons sit under
/// it for anyone using a screen reader or who can't drag (AC4).
///
/// The first avatar shown after the app opens makes one slow turn and
/// settles facing forward. That and the momentum are left out when the phone
/// asks for fewer animations.
///
/// [overlay] draws on top of the body at the same angle, for the
/// measurement lines (US-072) and the fit map labels (US-079). The avatar
/// moves over to leave a column for their labels.
///
/// For try-on (US-077) the garment is painted in [garmentColour]. With the
/// fit map on (US-079 AC1), [areaColours] paints the chest, waist and hip of
/// the garment in their fit colours instead.
class AvatarView extends StatefulWidget {
  final AvatarMesh mesh;

  /// ARGB colours for the skin and the hair.
  final int skinColour;
  final int hairColour;
  final int? garmentColour;
  final Map<String, int>? areaColours;
  final Widget Function(double yaw)? overlay;

  /// Whether this view may play the opening turn.
  final bool openingTurn;

  const AvatarView({
    super.key,
    required this.mesh,
    required this.skinColour,
    required this.hairColour,
    this.garmentColour,
    this.areaColours,
    this.overlay,
    this.openingTurn = true,
  });

  /// Set once the opening turn has been shown. Tests set it to skip the turn.
  static bool openingTurnShown = false;

  @override
  State<AvatarView> createState() => _AvatarViewState();
}

class _AvatarViewState extends State<AvatarView> with SingleTickerProviderStateMixin {
  static const double _radiansPerPixel = 0.012;

  /// The current turn in radians; 0 faces forward. Changing it repaints the
  /// avatar and its overlay without rebuilding the screen.
  late final AnimationController _yaw = AnimationController.unbounded(vsync: this, value: 0);
  final AvatarRenderer _renderer = AvatarRenderer();
  bool _started = false;

  bool get _still => MediaQuery.of(context).disableAnimations;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.openingTurn || AvatarView.openingTurnShown || _still) return;
    AvatarView.openingTurnShown = true;
    _goTo(2 * math.pi, const Duration(milliseconds: 4200), Curves.easeInOutCubic);
  }

  @override
  void dispose() {
    _yaw.dispose();
    super.dispose();
  }

  /// Turns to [angle], then counts it from 0 again.
  void _goTo(double angle, Duration time, Curve curve) {
    if (_still) {
      _yaw.value = _short(angle);
      return;
    }
    _yaw.animateTo(angle, duration: time, curve: curve).then((_) {
      if (mounted) _yaw.value = _short(angle);
    });
  }

  /// The same angle between -180 and 180 degrees.
  static double _short(double angle) {
    const full = 2 * math.pi;
    final a = angle % full;
    if ((a - full).abs() < 1e-9 || a < 1e-9) return 0;
    return a > math.pi ? a - full : a;
  }

  void _drag(DragUpdateDetails d) => _yaw.value += d.delta.dx * _radiansPerPixel;

  void _release(DragEndDetails d) {
    final speed = ((d.primaryVelocity ?? 0) * _radiansPerPixel).clamp(-4.5, 4.5).toDouble();
    if (_still || speed.abs() < 0.3) return;
    _yaw.animateWith(FrictionSimulation(0.03, _yaw.value, speed, tolerance: const Tolerance(velocity: 0.03)));
  }

  /// AC3: turns back the short way round to face forward.
  void _faceForward() {
    _yaw.value = _short(_yaw.value);
    _goTo(0, const Duration(milliseconds: 450), Curves.easeOutCubic);
  }

  void _turn(double by) =>
      _goTo(_yaw.value + by, const Duration(milliseconds: 350), Curves.easeOutCubic);

  @override
  Widget build(BuildContext context) {
    final overlay = widget.overlay;
    return Column(
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onHorizontalDragDown: (_) => _yaw.stop(),
            onHorizontalDragUpdate: _drag,
            onHorizontalDragEnd: _release,
            onDoubleTap: _faceForward,
            child: Semantics(
              label: AppStrings.avatarSemantics,
              child: StudioBackdrop(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: AvatarPainter(
                          mesh: widget.mesh,
                          yaw: _yaw,
                          renderer: _renderer,
                          hasLabels: overlay != null,
                          dark: ThemeController.instance.isDark,
                          colours: AvatarColours(
                            skin: widget.skinColour,
                            hair: widget.hairColour,
                            garment: widget.garmentColour,
                            areas: widget.areaColours,
                          ),
                        ),
                      ),
                    ),
                    if (overlay != null)
                      RepaintBoundary(
                        child: AnimatedBuilder(animation: _yaw, builder: (_, __) => overlay(_yaw.value)),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: AppStrings.turnLeft,
              onPressed: () => _turn(-math.pi / 6),
              icon: Icon(Icons.rotate_left, color: AppColors.blue),
            ),
            TextButton(onPressed: _faceForward, child: Text(AppStrings.faceForward)),
            IconButton(
              tooltip: AppStrings.turnRight,
              onPressed: () => _turn(math.pi / 6),
              icon: Icon(Icons.rotate_right, color: AppColors.blue),
            ),
          ],
        ),
      ],
    );
  }
}

/// Paints the avatar and its shadow on the floor. It repaints when [yaw]
/// moves, at O(points + triangles) a frame (see AvatarRenderer), and never
/// fits the body or cuts the clothes again.
class AvatarPainter extends CustomPainter {
  final AvatarMesh mesh;
  final Animation<double> yaw;
  final AvatarRenderer renderer;
  final AvatarColours colours;
  final bool hasLabels;
  final bool dark;

  AvatarPainter({
    required this.mesh,
    required this.yaw,
    required this.renderer,
    required this.colours,
    this.hasLabels = false,
    this.dark = false,
  }) : super(repaint: yaw);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final view = AvatarProjector.of(mesh, yaw.value, size.width, size.height,
        labelSpace: hasLabels ? AvatarProjector.labelSpaceFor(size.width) : 0);
    paintFloorShadow(canvas, Offset(view.centreX, view.floorY), view.scale * mesh.heightCm / 170, dark: dark);
    final vertices = renderer.render(mesh, colours, view);
    if (vertices == null) return;
    canvas.drawVertices(vertices, BlendMode.dst, Paint());
    vertices.dispose();
  }

  @override
  bool shouldRepaint(AvatarPainter old) =>
      old.mesh != mesh || old.colours != colours || old.hasLabels != hasLabels || old.dark != dark;
}
