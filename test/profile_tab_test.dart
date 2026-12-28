import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:naap/constants/app_strings.dart';
import 'package:naap/models/shop.dart';
import 'package:naap/models/user_profile.dart';
import 'package:naap/screens/settings_screen.dart';
import 'package:naap/screens/tabs/profile_tab.dart';

/// US-018: the Instagram-style Profile tab and the Settings screen.
/// The tab gets its data from a fake loader, so no Firebase is needed.
void main() {
  // Tall enough that every Settings tile is built at once.
  void useTallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
  }

  Future<void> pumpProfile(WidgetTester tester, ProfileData data) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(MaterialApp(
      home: ProfileTab(scrollController: scroll, loader: ({required bool fresh}) async => data),
    ));
    await tester.pumpAndSettle();
  }

  const shopper = ProfileData(profile: UserProfile(name: 'Asha Rai'), following: 3);

  final owner = ProfileData(
    profile: const UserProfile(name: 'Bikash Thapa'),
    shop: Shop(
      id: 'shop1',
      name: 'Bikash Wear',
      pan: '123456789',
      phone: '9812345678',
      address: 'Kathmandu',
      bio: 'Kurta and jackets',
      followers: 12500,
      createdAt: DateTime(2026, 12, 1),
    ),
    following: 2,
  );

  testWidgets('Settings shows every tile the Profile tab used to have, except Sell on NAAP', (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();

    for (final text in [
      AppStrings.settings,
      AppStrings.account,
      AppStrings.editProfile,
      AppStrings.height,
      AppStrings.changePassword,
      AppStrings.sizesHeading,
      AppStrings.myMeasurements,
      AppStrings.familyProfiles,
      AppStrings.preferences,
      AppStrings.fit,
      AppStrings.styles,
      AppStrings.brands,
      AppStrings.language,
      AppStrings.appearance,
      AppStrings.following,
      AppStrings.helpAndFeedback,
      AppStrings.logOut,
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text(AppStrings.sellOnNaap), findsNothing);
  });

  testWidgets('a shopper sees Following and Saved, and no Posts tab', (tester) async {
    await pumpProfile(tester, shopper);

    expect(find.text('Asha Rai'), findsWidgets); // app bar and under the photo
    expect(find.bySemanticsLabel(AppStrings.profileStat(3, AppStrings.following)), findsOneWidget);
    expect(find.bySemanticsLabel(AppStrings.profileStat(0, AppStrings.tabSaved)), findsOneWidget);
    expect(find.text(AppStrings.posts), findsNothing);
    expect(find.text(AppStrings.followers), findsNothing);
    expect(find.byIcon(Icons.grid_on), findsNothing);
    expect(find.text(AppStrings.nothingSaved), findsOneWidget);
  });

  testWidgets('a shopper sees the Sell on NAAP card and Share profile, not Your shop', (tester) async {
    await pumpProfile(tester, shopper);

    expect(find.bySemanticsLabel(AppStrings.sellCardSemantics(AppStrings.sellOnNaap, AppStrings.sellOnNaapHelp)),
        findsOneWidget);
    // Shown once, in the card, never also as the header button.
    expect(find.text(AppStrings.sellOnNaap), findsOneWidget);
    expect(find.text(AppStrings.shareProfile), findsOneWidget);
    expect(find.text(AppStrings.yourShop), findsNothing);
  });

  testWidgets('a shop owner sees Posts, Followers and Following', (tester) async {
    await pumpProfile(tester, owner);

    expect(find.bySemanticsLabel(AppStrings.profileStat(0, AppStrings.posts)), findsOneWidget);
    expect(find.bySemanticsLabel(AppStrings.profileStat(12500, AppStrings.followers)), findsOneWidget);
    expect(find.bySemanticsLabel(AppStrings.profileStat(2, AppStrings.following)), findsOneWidget);
    expect(find.text('12.5K'), findsOneWidget);
    expect(find.text(AppStrings.tabSaved), findsNothing);
    expect(find.text('Kurta and jackets'), findsOneWidget);
    expect(find.text(AppStrings.pendingApproval), findsOneWidget);
    expect(find.text(AppStrings.yourShop), findsOneWidget);
    expect(find.text(AppStrings.sellOnNaap), findsNothing); // no card
    expect(find.text(AppStrings.shareProfile), findsNothing);
    expect(find.byIcon(Icons.grid_on), findsOneWidget);
    expect(find.text(AppStrings.profileNoPosts), findsOneWidget);
  });

  testWidgets('the menu button opens Settings', (tester) async {
    await pumpProfile(tester, shopper);

    await tester.tap(find.byTooltip(AppStrings.settings));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text(AppStrings.changePassword), findsOneWidget);
  });

  testWidgets('pulling down reloads with fresh reads', (tester) async {
    final calls = <bool>[];
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(MaterialApp(
      home: ProfileTab(
        scrollController: scroll,
        loader: ({required bool fresh}) async {
          calls.add(fresh);
          return shopper;
        },
      ),
    ));
    await tester.pumpAndSettle();
    expect(calls, [false]);

    await tester.fling(find.text(AppStrings.nothingSaved), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(calls, [false, true]);
  });

  testWidgets('Share profile copies the name and says Copied', (tester) async {
    String? copied;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await pumpProfile(tester, shopper);

    await tester.tap(find.text(AppStrings.shareProfile));
    await tester.pump();

    expect(copied, AppStrings.shareProfileText('Asha Rai'));
    expect(find.text(AppStrings.copied), findsOneWidget);
  });
}
