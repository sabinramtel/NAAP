import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:naap/constants/app_strings.dart';
import 'package:naap/constants/app_theme.dart';
import 'package:naap/models/family_member.dart';
import 'package:naap/models/measurements.dart';
import 'package:naap/models/post.dart';
import 'package:naap/models/shop.dart';
import 'package:naap/models/user_profile.dart';
import 'package:naap/screens/saved_board_screen.dart';
import 'package:naap/screens/settings_screen.dart';
import 'package:naap/screens/tabs/profile_tab.dart';
import 'package:naap/services/saved_store.dart';
import 'package:naap/services/theme_controller.dart';
import 'package:naap/utils/size_recommender.dart';
import 'package:naap/widgets/ui/skeleton.dart';

/// US-018: the Fit Profile tab and the Settings screen.
/// The tab gets its data from a fake loader, so no Firebase is needed.
void main() {
  // Tall enough that every Settings tile is built at once.
  void useTallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
  }

  Future<void> pumpProfile(WidgetTester tester, ProfileData data) async {
    useTallScreen(tester); // the whole page, so nothing has to be scrolled to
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

    expect(find.text('Asha Rai'), findsWidgets); // header, under the photo and on the Fit ID
    expect(find.bySemanticsLabel(AppStrings.profileStat(3, AppStrings.following)), findsOneWidget);
    expect(find.bySemanticsLabel(AppStrings.profileStat(0, AppStrings.tabSaved)), findsOneWidget);
    expect(find.bySemanticsLabel(AppStrings.profileStat(0, AppStrings.scans)), findsOneWidget);
    expect(find.text(AppStrings.posts), findsNothing);
    expect(find.text(AppStrings.followers), findsNothing);
    expect(find.byIcon(Icons.grid_on), findsNothing);
    expect(find.text(AppStrings.nothingSaved), findsOneWidget);
    expect(find.text('Tap the heart on a post to keep it here'), findsOneWidget);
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
    useTallScreen(tester);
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

  final scanned = Measurements(
    chest: 92,
    waist: 80,
    hip: 98,
    shoulder: 42,
    inseam: 76,
    sleeve: 58,
    takenAt: DateTime.now().subtract(const Duration(days: 3)),
  );

  Post post(String id, {Garment garment = Garment.top, int price = 1000}) => Post(
        id: id,
        shopId: 'shop1',
        shopName: 'Bikash Wear',
        title: 'Item $id',
        garment: garment,
        priceNpr: price,
        sizes: const ['M'],
        createdAt: DateTime(2026, 12, 1),
      );

  testWidgets('no measurements: the Fit ID card offers a scan or typing', (tester) async {
    await pumpProfile(tester, shopper);

    expect(find.text(AppStrings.fitId), findsOneWidget);
    expect(find.text(AppStrings.fitIdEmptyTitle), findsOneWidget);
    expect(find.text(AppStrings.scanMyBody), findsOneWidget);
    expect(find.text(AppStrings.enterMeasurements), findsOneWidget);
    expect(find.text(AppStrings.usualSizes), findsNothing);
    expect(find.text(AppStrings.rescan), findsNothing);
  });

  testWidgets('the Fit ID card shows the values, how they were measured and the usual sizes', (tester) async {
    await pumpProfile(
      tester,
      ProfileData(
        profile: const UserProfile(name: 'Asha Rai', heightCm: 165, fit: 'regular'),
        measurements: scanned,
        myMeasurements: scanned,
        scans: 2,
      ),
    );

    for (final text in ['165.0 cm', '92.0 cm', '80.0 cm', '98.0 cm', 'Regular fit', 'Body scan, 3 days ago']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    // Chest 92 needs 93: M (98). Waist 80 needs 81: 32 (83). Hip 98 needs 99: M (100).
    expect(find.text('Tops M', findRichText: true), findsOneWidget);
    expect(find.text('Jeans 32', findRichText: true), findsOneWidget);
    expect(find.text('Dresses M', findRichText: true), findsOneWidget);
    expect(find.text(AppStrings.rescan), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Fit ID for Asha Rai')), findsOneWidget);
  });

  testWidgets('sample measurements say so and name both sizes when between two', (tester) async {
    // Height 164: chest 91, waist 78 and hip 92.5.
    await pumpProfile(
      tester,
      ProfileData(
        profile: const UserProfile(name: 'Asha Rai', heightCm: 164),
        measurements: Measurements.sample(164),
      ),
    );

    expect(find.text(AppStrings.estimatedFromHeight), findsOneWidget);
    expect(find.text('Tops M', findRichText: true), findsOneWidget);
    expect(find.text(AppStrings.betweenShort('S', 'M')), findsNWidgets(2)); // tops and dresses
  });

  testWidgets('the ring and the checklist count what is done', (tester) async {
    await pumpProfile(
      tester,
      ProfileData(
        profile: const UserProfile(name: 'Asha Rai', heightCm: 165, fit: 'slim', styles: ['casual']),
        measurements: scanned,
        myMeasurements: scanned,
      ),
    );

    expect(find.bySemanticsLabel(AppStrings.profileCompleteOf(4, 7)), findsOneWidget);
    await tester.tap(find.text(AppStrings.profileDone(4, 7)));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.finishProfile), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNWidgets(4));
    // Photo and brands have Add; the email has Resend.
    expect(find.text(AppStrings.add), findsNWidgets(2));
    expect(find.text(AppStrings.resendEmail), findsOneWidget);
  });

  testWidgets('shopping for family: the Fit ID card is theirs, the checklist stays mine', (tester) async {
    const sita = FamilyMember(id: '1', name: 'Sita', relation: Relation.child, heightCm: 120);
    await pumpProfile(
      tester,
      ProfileData(
        profile: const UserProfile(name: 'Asha Rai', heightCm: 165),
        family: const [sita],
        active: sita,
        myMeasurements: scanned,
      ),
    );

    expect(find.bySemanticsLabel(AppStrings.shoppingForName('Sita')), findsOneWidget);
    expect(find.bySemanticsLabel(AppStrings.shopForName(AppStrings.me)), findsOneWidget);
    expect(find.text('Sita'), findsNWidgets(2)); // under the avatar and on the card
    expect(find.text(AppStrings.fitIdEmptyTitle), findsOneWidget);
    expect(find.text(AppStrings.profileDone(2, 7)), findsOneWidget); // height and my scan
  });

  testWidgets('without family there is only an Add family button', (tester) async {
    await pumpProfile(tester, shopper);

    expect(find.text(AppStrings.addFamily), findsOneWidget);
    expect(find.text(AppStrings.shoppingFor), findsNothing);
  });

  testWidgets('Saved marks price drops, and Boards groups the items', (tester) async {
    await pumpProfile(
      tester,
      ProfileData(
        profile: const UserProfile(name: 'Asha Rai'),
        saved: [SavedItem(post('a'), 1000), SavedItem(post('b', garment: Garment.jeans, price: 800), 1000)],
      ),
    );

    expect(find.text(AppStrings.priceDropped), findsOneWidget);
    await tester.tap(find.byIcon(Icons.dashboard_outlined));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.tops), findsOneWidget);
    expect(find.text(AppStrings.jeans), findsOneWidget);
    expect(find.text(AppStrings.dresses), findsNothing);
    await tester.ensureVisible(find.text(AppStrings.boardPriceDrops));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.boardPriceDrops));
    await tester.pumpAndSettle();

    expect(find.byType(SavedBoardScreen), findsOneWidget);
    expect(find.bySemanticsLabel('Item b. ${AppStrings.priceDropped}'), findsOneWidget);
    expect(find.bySemanticsLabel('Item a'), findsNothing);
  });

  testWidgets('the first load shows skeletons, not a spinner', (tester) async {
    useTallScreen(tester);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(MaterialApp(
      home: ProfileTab(
        scrollController: scroll,
        loader: ({required bool fresh}) => Future.delayed(const Duration(seconds: 1), () => shopper),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(Skeleton), findsNWidgets(3)); // numbers, Fit ID and grid
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byType(Skeleton), findsNothing);
  });

  testWidgets('tapping Saved on a small phone brings the tabs to the top, and the header closes', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(MaterialApp(
      home: ProfileTab(scrollController: scroll, loader: ({required bool fresh}) async => shopper),
    ));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(AppStrings.tabSaved));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.tabSaved));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.byType(TabBar)).dy, kToolbarHeight);
    expect(scroll.offset, scroll.position.maxScrollExtent); // nothing saved, so no more to see
    // Opening another tab keeps the bar where it is.
    await tester.tap(find.byIcon(Icons.dashboard_outlined));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.noBoards), findsOneWidget);
    expect(tester.getTopLeft(find.byType(TabBar)).dy, kToolbarHeight);
  });

  // The fullest page there is, on a small phone, in both modes.
  for (final appearance in [AppAppearance.light, AppAppearance.dark]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('nothing overflows at text scale $scale in ${appearance.name} mode', (tester) async {
        final before = ThemeController.instance.value;
        ThemeController.instance.value = appearance;
        addTearDown(() => ThemeController.instance.value = before);
        tester.view.physicalSize = const Size(320 * 3, 640 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        const family = [
          FamilyMember(id: '1', name: 'Sita Kumari Shrestha', relation: Relation.child, heightCm: 120),
          FamilyMember(id: '2', name: 'Ram', relation: Relation.parent, heightCm: 170),
        ];
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        await tester.pumpWidget(MaterialApp(
          theme: AppTheme.build(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: ProfileTab(
            scrollController: scroll,
            loader: ({required bool fresh}) async => ProfileData(
              profile: const UserProfile(
                name: 'Asha Laxmi Rajbhandari Shrestha',
                heightCm: 164,
                styles: ['casual', 'formal', 'ethnic'],
                brands: ['levis', 'marks'],
              ),
              family: family,
              active: family.first,
              measurements: Measurements.sample(164),
              following: 12500,
              saved: [SavedItem(post('a', price: 1), 2), SavedItem(post('b', garment: Garment.dress), 1000)],
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        for (var i = 0; i < 12; i++) {
          await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
          await tester.pump();
        }
        scroll.jumpTo(scroll.position.maxScrollExtent);
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.dashboard_outlined));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.boardPriceDrops), findsOneWidget);
        expect(tester.takeException(), isNull);

        // The checklist sheet too.
        scroll.jumpTo(200);
        await tester.pumpAndSettle();
        await tester.tap(find.text(AppStrings.profileDone(3, 7)));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.finishProfile), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
