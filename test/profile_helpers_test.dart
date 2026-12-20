import 'package:flutter_test/flutter_test.dart';
import 'package:naap/utils/profile_helpers.dart';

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
}
