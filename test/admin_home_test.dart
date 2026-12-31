import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:naap/constants/app_strings.dart';
import 'package:naap/models/shop.dart';
import 'package:naap/screens/team_review_screen.dart';
import 'package:naap/services/admin_store.dart';

/// US-075: the team account's own first screen, with live pending shops.
/// The shops come from a fake stream, so no Firebase is needed.
void main() {
  Shop shop(String id, DateTime asked) => Shop(
        id: id,
        name: 'Shop $id',
        pan: '123456789',
        phone: '9812345678',
        address: 'Kathmandu',
        createdAt: asked,
      );

  test('the shop that waited longest comes first', () {
    final sorted = AdminStore.oldestFirst([
      shop('new', DateTime(2026, 12, 30)),
      shop('old', DateTime(2026, 12, 1)),
      shop('mid', DateTime(2026, 12, 15)),
    ]);
    expect([for (final s in sorted) s.id], ['old', 'mid', 'new']);
  });

  test('the count stops at 20+', () {
    expect(AdminStore.countLabel(1), '1');
    expect(AdminStore.countLabel(20), '20');
    expect(AdminStore.countLabel(21), '20+');
  });

  testWidgets('new shops appear by themselves and the tab counts them', (tester) async {
    final shops = StreamController<List<Shop>>();
    addTearDown(() {
      shops.close();
    });
    await tester.pumpWidget(MaterialApp(home: TeamReviewScreen(home: true, shops: () => shops.stream)));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    shops.add([]);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.nothingToReview), findsOneWidget);
    expect(find.text(AppStrings.reviewShops), findsOneWidget);

    shops.add([shop('a', DateTime.now())]);
    await tester.pumpAndSettle();
    expect(find.text('Shop a'), findsOneWidget);
    expect(find.text(AppStrings.approve), findsOneWidget);
    expect(find.text(AppStrings.reviewShopsCount('1')), findsOneWidget);
  });

  testWidgets('only the home version has Go to app and Log out', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: TeamReviewScreen(key: const Key('home'), home: true, shops: () => Stream.value(const <Shop>[])),
    ));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.adminHome), findsOneWidget);
    expect(find.text(AppStrings.goToApp), findsOneWidget);
    expect(find.byIcon(Icons.logout), findsOneWidget);

    await tester.pumpWidget(MaterialApp(
      home: TeamReviewScreen(key: const Key('settings'), shops: () => Stream.value(const <Shop>[])),
    ));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.teamReview), findsOneWidget);
    expect(find.text(AppStrings.goToApp), findsNothing);
    expect(find.byIcon(Icons.logout), findsNothing);
  });

  testWidgets('an error shows Try again, which starts over', (tester) async {
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      home: TeamReviewScreen(
        shops: () => ++calls == 1 ? Stream<List<Shop>>.error('offline') : Stream.value(const <Shop>[]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.shopsNotLoaded), findsOneWidget);

    await tester.tap(find.text(AppStrings.tryAgain));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text(AppStrings.nothingToReview), findsOneWidget);
  });
}
