import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:naap/constants/app_strings.dart';
import 'package:naap/constants/app_theme.dart';
import 'package:naap/widgets/ui/fade_in_image_bytes.dart';
import 'package:naap/widgets/ui/pressable.dart';
import 'package:naap/widgets/ui/skeleton.dart';
import 'package:naap/widgets/ui/snap_scroll_physics.dart';
import 'package:naap/widgets/ui/state_view.dart';

/// US-060: the shared UI widgets.
void main() {
  Widget app(Widget child, {bool reduceMotion = false}) => MaterialApp(
        theme: AppTheme.build(),
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Scaffold(body: Center(child: child)),
        ),
      );

  group('StateView', () {
    testWidgets('shows the title, message and a working button', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(app(StateView(
        icon: Icons.favorite_border,
        title: 'Nothing here',
        message: 'Add something',
        actionLabel: 'Go',
        onAction: () => tapped++,
      )));

      expect(find.text('Nothing here'), findsOneWidget);
      expect(find.text('Add something'), findsOneWidget);
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      await tester.tap(find.text('Go'));
      expect(tapped, 1);
    });

    testWidgets('hides the button when there is no action', (tester) async {
      await tester.pumpWidget(app(const StateView(icon: Icons.inbox, title: 'Empty', actionLabel: 'Go')));
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('error and offline use the shared text and Try again', (tester) async {
      await tester.pumpWidget(app(StateView.error(onRetry: () {})));
      expect(find.text(AppStrings.errorTitle), findsOneWidget);
      expect(find.text(AppStrings.tryAgain), findsOneWidget);

      await tester.pumpWidget(app(StateView.offline(onRetry: () {})));
      expect(find.text(AppStrings.offlineTitle), findsOneWidget);
    });

    testWidgets('fits at text scale 2.0 on a small phone', (tester) async {
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.build(),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(320, 640), textScaler: TextScaler.linear(2)),
          child: Scaffold(body: SingleChildScrollView(child: StateView.error(onRetry: () {}))),
        ),
      ));
      expect(tester.takeException(), isNull);
    });
  });

  group('Skeleton', () {
    testWidgets('with animations off it draws still blocks and settles', (tester) async {
      await tester.pumpWidget(app(const SizedBox(width: 300, child: Skeleton.feedCard()), reduceMotion: true));
      // No shimmer means nothing keeps scheduling frames.
      await tester.pumpAndSettle();
      expect(find.byType(SkeletonBlock), findsWidgets);
      expect(find.byType(ShaderMask), findsNothing);
    });

    testWidgets('with animations on it shimmers through one ShaderMask', (tester) async {
      await tester.pumpWidget(app(const SizedBox(width: 300, child: Skeleton.listTile())));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(ShaderMask), findsOneWidget);
    });

    testWidgets('screen readers hear Loading once', (tester) async {
      await tester.pumpWidget(app(const SizedBox(width: 300, child: Skeleton.listTile()), reduceMotion: true));
      expect(find.bySemanticsLabel(AppStrings.loading), findsOneWidget);
    });
  });

  group('Pressable', () {
    testWidgets('lets the child take the tap and springs back', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(app(Pressable(
        child: TextButton(onPressed: () => tapped++, child: const Text('Card')),
      )));
      final gesture = await tester.startGesture(tester.getCenter(find.text('Card')));
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, Pressable.pressedScale);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
      expect(tapped, 1);
    });

    testWidgets('never shrinks when the phone asks for fewer animations', (tester) async {
      await tester.pumpWidget(app(Pressable(onTap: () {}, child: const Text('Card')), reduceMotion: true));
      final gesture = await tester.startGesture(tester.getCenter(find.text('Card')));
      await tester.pump();
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
      await gesture.up();
    });
  });

  testWidgets('FadeInImageBytes keeps its aspect ratio with no photo', (tester) async {
    await tester.pumpWidget(app(const SizedBox(width: 200, child: FadeInImageBytes(bytes: null))));
    expect(tester.getSize(find.byType(FadeInImageBytes)), const Size(200, 250));
    expect(find.byIcon(Icons.checkroom), findsOneWidget);
  });

  group('SnapScrollPhysics.snapTarget', () {
    double snap(double offset, double velocity) =>
        SnapScrollPhysics.snapTarget(offset: offset, velocity: velocity, itemExtent: 100, maxExtent: 450);

    test('a slow stop goes to the nearest card', () {
      expect(snap(140, 0), 100);
      expect(snap(160, 0), 200);
    });

    test('a fling goes on to the next card in its direction', () {
      expect(snap(110, 500), 200);
      expect(snap(190, -500), 100);
    });

    test('never goes past either end of the row', () {
      expect(snap(440, 500), 450);
      expect(snap(10, -500), 0);
    });

    test('a zero item width just clamps', () {
      expect(SnapScrollPhysics.snapTarget(offset: 900, velocity: 0, itemExtent: 0, maxExtent: 450), 450);
    });
  });
}
