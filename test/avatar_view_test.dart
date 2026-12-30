import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:naap/constants/app_strings.dart';
import 'package:naap/models/avatar.dart';
import 'package:naap/utils/avatar_mesh.dart';
import 'package:naap/utils/body_model.dart';
import 'package:naap/widgets/avatar/avatar_view.dart';
import 'package:naap/widgets/avatar/posed_avatar.dart';

/// US-070, US-076: turning the avatar, the opening turn and the poses.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(BodyModel.load);

  const shape = AvatarShape(heightCm: 170, chest: 98, waist: 84, hip: 100, shoulder: 44, inseam: 78);
  var yaw = 0.0;
  late AvatarMesh shown;

  Future<void> open(WidgetTester tester, {bool still = false, bool openingTurn = false}) async {
    AvatarView.openingTurnShown = !openingTurn;
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: const Size(800, 600), disableAnimations: still),
        child: Scaffold(
          body: PosedAvatar(
            shape: shape,
            avatar: Avatar(createdAt: DateTime(2026)),
            overlay: (mesh, angle) {
              yaw = angle;
              shown = mesh;
              return const SizedBox();
            },
          ),
        ),
      ),
    ));
  }

  testWidgets('the first avatar makes one slow turn and settles facing forward', (tester) async {
    await open(tester, openingTurn: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2100));
    expect(yaw, closeTo(math.pi, 0.3));
    await tester.pumpAndSettle();
    expect(yaw, 0);

    await tester.pumpWidget(const SizedBox());
    AvatarView.openingTurnShown = true;
    await open(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(yaw, 0);
  });

  testWidgets('a drag keeps a little momentum, then stops where it is', (tester) async {
    await open(tester);
    await tester.fling(find.byType(AvatarView), const Offset(100, 0), 1000);
    await tester.pump();
    final released = yaw;
    expect(released, greaterThan(0.5));
    await tester.pumpAndSettle();
    expect(yaw, greaterThan(released + 0.2));
    expect(yaw, lessThan(released + 1.6));

    await tester.tap(find.text(AppStrings.faceForward));
    await tester.pumpAndSettle();
    expect(yaw, 0);
  });

  testWidgets('a double-tap faces forward', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip(AppStrings.turnRight));
    await tester.pumpAndSettle();
    expect(yaw, closeTo(math.pi / 6, 1e-6));
    final body = tester.getCenter(find.byType(AvatarView));
    await tester.tapAt(body);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(body);
    await tester.pumpAndSettle();
    expect(yaw, 0);
  });

  testWidgets('with animations off there is no opening turn, momentum or easing', (tester) async {
    await open(tester, still: true, openingTurn: true);
    await tester.pump(const Duration(seconds: 1));
    expect(yaw, 0);
    await tester.fling(find.byType(AvatarView), const Offset(100, 0), 1000);
    await tester.pump();
    final released = yaw;
    await tester.pump(const Duration(seconds: 1));
    expect(yaw, released);
    await tester.tap(find.text(AppStrings.poseWalking));
    await tester.pump();
    expect(shown.pose, AvatarPose.walking);
  });

  testWidgets('a pose eases in over 700 ms and keeps the same clothes', (tester) async {
    await open(tester);
    final before = shown.outfit;
    await tester.tap(find.text(AppStrings.poseArmsRaised));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(shown.pose.armRaise, closeTo(1.3, 0.1));
    await tester.pump(const Duration(milliseconds: 360));
    expect(shown.pose, AvatarPose.armsRaised);
    expect(identical(shown.outfit, before), isTrue);
  });

  testWidgets('a screen reader hears what it is and how to turn it', (tester) async {
    await open(tester);
    expect(find.bySemanticsLabel(AppStrings.avatarSemantics), findsOneWidget);
    expect(find.byTooltip(AppStrings.turnLeft), findsOneWidget);
  });
}
