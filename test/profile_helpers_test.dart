import 'package:flutter_test/flutter_test.dart';
import 'package:naap/constants/app_strings.dart';
import 'package:naap/models/measurements.dart';
import 'package:naap/models/post.dart';
import 'package:naap/models/user_profile.dart';
import 'package:naap/services/saved_store.dart';
import 'package:naap/utils/profile_helpers.dart';
import 'package:naap/utils/size_recommender.dart';

void main() {
  final today = DateTime(2026, 11, 27);

  test('turns 18 today counts as 18', () {
    expect(ProfileHelpers.isOldEnough(DateTime(2008, 11, 27), today), isTrue);
  });

  test('turns 18 tomorrow is still 17', () {
    expect(ProfileHelpers.isOldEnough(DateTime(2008, 11, 28), today), isFalse);
  });

  test('initials', () {
    expect(ProfileHelpers.initials('Aarohi Shrestha'), 'AS');
    expect(ProfileHelpers.initials('sajana'), 'S');
    expect(ProfileHelpers.initials('  '), '?');
  });

  group('compactCount, US-018', () {
    test('small numbers stay whole with commas', () {
      expect(ProfileHelpers.compactCount(0), '0');
      expect(ProfileHelpers.compactCount(7), '7');
      expect(ProfileHelpers.compactCount(999), '999');
      expect(ProfileHelpers.compactCount(1234), '1,234');
      expect(ProfileHelpers.compactCount(9999), '9,999');
    });

    test('thousands get K with one decimal, rounded down', () {
      expect(ProfileHelpers.compactCount(10000), '10K');
      expect(ProfileHelpers.compactCount(12500), '12.5K');
      expect(ProfileHelpers.compactCount(12590), '12.5K');
      expect(ProfileHelpers.compactCount(999999), '999.9K');
    });

    test('millions and billions', () {
      expect(ProfileHelpers.compactCount(1000000), '1M');
      expect(ProfileHelpers.compactCount(1250000), '1.2M');
      expect(ProfileHelpers.compactCount(1000000000), '1B');
    });

    test('a negative number shows 0', () {
      expect(ProfileHelpers.compactCount(-3), '0');
    });
  });

  group('US-018 completeness', () {
    final scan = Measurements.fromJson(Measurements.sample(165).toJson()..['isSample'] = false);

    test('nothing done before setup', () {
      final c = ProfileHelpers.completeness(profile: null, emailVerified: false, measurements: null);
      expect(c.count, 0);
      expect(c.total, 7);
      expect(c.isComplete, isFalse);
    });

    test('all seven done', () {
      final c = ProfileHelpers.completeness(
        profile: const UserProfile(
            name: 'Asha', photoPath: 'a.jpg', heightCm: 165, fit: 'slim', styles: ['casual'], brands: ['zara']),
        emailVerified: true,
        measurements: scan,
      );
      expect(c.done, ProfileCheck.values.toSet());
      expect(c.isComplete, isTrue);
    });

    test('a sample and empty lists do not count', () {
      final c = ProfileHelpers.completeness(
        profile: const UserProfile(name: 'Asha', heightCm: 165, styles: [], brands: []),
        emailVerified: true,
        measurements: Measurements.sample(165),
      );
      expect(c.done, {ProfileCheck.email, ProfileCheck.height});
    });
  });

  group('US-018 boards', () {
    SavedItem item(String id, Garment garment, {int price = 100, int saved = 100, bool photo = true}) => SavedItem(
          Post(
            id: id,
            shopId: 's',
            shopName: 'Shop',
            title: id,
            garment: garment,
            priceNpr: price,
            sizes: const ['M'],
            cover: photo ? 'AAAA' : null,
            createdAt: DateTime(2026),
          ),
          saved,
        );

    test('nothing saved makes no boards', () => expect(ProfileHelpers.boardsOf(const []), isEmpty));

    test('one board per garment in use, items in order, and price drops last', () {
      final boards = ProfileHelpers.boardsOf([
        item('dress', Garment.dress),
        item('top1', Garment.top, price: 80),
        item('top2', Garment.top, price: 120), // dearer now, so not a drop
      ]);
      expect([for (final b in boards) b.kind],
          [SavedBoardKind.tops, SavedBoardKind.dresses, SavedBoardKind.priceDrops]);
      expect([for (final i in boards.first.items) i.post.id], ['top1', 'top2']);
      expect([for (final i in boards.last.items) i.post.id], ['top1']);
    });

    test('the collage uses the first four items that have a photo', () {
      final board = ProfileHelpers.boardsOf([
        item('0', Garment.top, photo: false),
        for (var i = 1; i <= 5; i++) item('$i', Garment.top),
      ]).single;
      expect(board.items.length, 6);
      expect([for (final p in board.covers) p.id], ['1', '2', '3', '4']);
    });
  });

  test('US-018 how the numbers were measured', () {
    final now = DateTime(2026, 12, 21, 9);
    Measurements taken(DateTime at, {bool typed = false}) => Measurements(
        chest: 90, waist: 75, hip: 95, shoulder: 40, inseam: 75, sleeve: 58, takenAt: at, typed: typed);
    String how(Measurements m) => ProfileHelpers.measuredHow(m, now);

    expect(how(Measurements.sample(165)), AppStrings.estimatedFromHeight);
    expect(how(taken(now, typed: true)), AppStrings.typedByYou);
    expect(how(taken(DateTime(2026, 12, 21, 1))), AppStrings.scannedToday);
    expect(how(taken(DateTime(2026, 12, 20, 23))), AppStrings.scannedYesterday); // 10 hours, but another day
    expect(how(taken(DateTime(2026, 12, 18))), 'Body scan, 3 days ago');
    expect(how(taken(DateTime(2026, 10, 1))), 'Body scan, 1 October 2026');
  });
}
