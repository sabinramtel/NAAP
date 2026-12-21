import '../constants/app_strings.dart';

/// Small helpers for the profile screens (US-011). All O(1) or O(n) in name length.
class ProfileHelpers {
  ProfileHelpers._();

  static const int minimumAge = 18;

  /// Age in full years on [today].
  static int ageOn(DateTime birthDate, DateTime today) {
    var age = today.year - birthDate.year;
    final hadBirthdayThisYear = today.month > birthDate.month ||
        (today.month == birthDate.month && today.day >= birthDate.day);
    if (!hadBirthdayThisYear) age--;
    return age;
  }

  static bool isOldEnough(DateTime birthDate, DateTime today) =>
      ageOn(birthDate, today) >= minimumAge;

  /// "Aanya Sharma" -> "AS", "aarohi" -> "A". Used when no photo is chosen.
  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  static String formatDate(DateTime d) {
    return '${d.day} ${AppStrings.monthNames[d.month - 1]} ${d.year}';
  }

  /// US-018: a number on the profile, written like Instagram does it.
  /// Below 10,000 it stays whole with commas (1,234). Bigger numbers get one
  /// decimal and K, M or B (12.5K, 1.2M). It rounds down, so 12,590 shows
  /// 12.5K and never more than there really is. O(digits).
  static String compactCount(int n) {
    if (n < 0) n = 0;
    if (n < 10000) return _withCommas(n);
    if (n < 1000000) return '${_oneDecimal(n, 1000)}K';
    if (n < 1000000000) return '${_oneDecimal(n, 1000000)}M';
    return '${_oneDecimal(n, 1000000000)}B';
  }

  /// [n] divided by [unit], rounded down to one decimal, with ".0" left off.
  static String _oneDecimal(int n, int unit) {
    final tenths = n * 10 ~/ unit;
    final whole = tenths ~/ 10;
    final rest = tenths % 10;
    return rest == 0 ? '$whole' : '$whole.$rest';
  }

  /// 1234 -> "1,234". One pass over the digits: O(digits).
  static String _withCommas(int n) {
    final digits = '$n';
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return out.toString();
  }
}
