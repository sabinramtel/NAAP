import '../constants/app_strings.dart';
import '../models/measurements.dart';
import '../models/post.dart';
import '../models/size_chart.dart';
import '../models/user_profile.dart';
import '../services/saved_store.dart';
import 'fit_map.dart';
import 'size_recommender.dart';

/// US-018: the 7 things that make a profile complete, in checklist order.
enum ProfileCheck { photo, email, height, measurements, fit, styles, brands }

/// US-018: which checks are done. At most 7 items: O(1) space.
class ProfileCompleteness {
  final Set<ProfileCheck> done;

  const ProfileCompleteness(this.done);

  int get count => done.length;
  int get total => ProfileCheck.values.length;
  bool get isComplete => count == total;
}

/// US-018: the boards on the Profile tab, in the order they show.
enum SavedBoardKind { tops, jeans, dresses, priceDrops }

/// US-018: saved items that belong together.
class SavedBoard {
  /// How many photos the collage shows.
  static const int maxCovers = 4;

  final SavedBoardKind kind;
  final List<SavedItem> items;

  /// The first posts with a photo, at most [maxCovers], for the collage.
  final List<Post> covers;

  const SavedBoard({required this.kind, required this.items, required this.covers});
}

/// US-018: the size someone usually wears for one kind of clothing.
class UsualSize {
  final Garment garment;
  final String size;

  /// The next size down when the body sits between two sizes.
  final String? tighterSize;

  const UsualSize({required this.garment, required this.size, this.tighterSize});
}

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

  /// US-018: how complete the profile is. Seven checks: O(1).
  /// Sample measurements don't count, since they are only guessed from height.
  static ProfileCompleteness completeness({
    required UserProfile? profile,
    required bool emailVerified,
    required Measurements? measurements,
  }) {
    return ProfileCompleteness({
      if (profile?.photoPath?.isNotEmpty ?? false) ProfileCheck.photo,
      if (emailVerified) ProfileCheck.email,
      if (profile?.heightCm != null) ProfileCheck.height,
      if (measurements != null && !measurements.isSample) ProfileCheck.measurements,
      if (profile?.fit != null) ProfileCheck.fit,
      if (profile?.styles?.isNotEmpty ?? false) ProfileCheck.styles,
      if (profile?.brands?.isNotEmpty ?? false) ProfileCheck.brands,
    });
  }

  /// US-018: groups saved items into boards in one pass: O(n) time and space.
  /// One board per kind of clothing, and Price drops for anything cheaper than
  /// when it was saved. Boards with nothing in them are left out, and items
  /// keep their order (newest save first).
  static List<SavedBoard> boardsOf(List<SavedItem> saved) {
    final items = {for (final k in SavedBoardKind.values) k: <SavedItem>[]};
    final covers = {for (final k in SavedBoardKind.values) k: <Post>[]};
    void put(SavedBoardKind kind, SavedItem item) {
      items[kind]!.add(item);
      if (item.post.cover != null && covers[kind]!.length < SavedBoard.maxCovers) covers[kind]!.add(item.post);
    }

    for (final item in saved) {
      put(
        switch (item.post.garment) {
          Garment.top => SavedBoardKind.tops,
          Garment.jeans => SavedBoardKind.jeans,
          Garment.dress => SavedBoardKind.dresses,
        },
        item,
      );
      if (item.priceDropped) put(SavedBoardKind.priceDrops, item);
    }
    return [
      for (final k in SavedBoardKind.values)
        if (items[k]!.isNotEmpty) SavedBoard(kind: k, items: items[k]!, covers: covers[k]!),
    ];
  }

  /// US-018: the usual size for each kind of clothing, from NAAP's standard
  /// charts. O(sizes x areas) per garment, so it runs once per load.
  static List<UsualSize> usualSizes(Measurements m, FitPreference fit) {
    final out = <UsualSize>[];
    for (final garment in Garment.values) {
      final advice =
          FitMap.recommend(garment: garment, measurements: m, chart: BrandSizeChart.standard(garment), fit: fit);
      if (advice != null) out.add(UsualSize(garment: garment, size: advice.size, tighterSize: advice.tighterSize));
    }
    return out;
  }

  /// US-018: how the numbers were measured, for the Fit ID card. O(1).
  static String measuredHow(Measurements m, DateTime now) {
    if (m.isSample) return AppStrings.estimatedFromHeight;
    if (m.typed) return AppStrings.typedByYou;
    // Whole calendar days, counted in UTC so a clock change can't lose one.
    final days = DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(m.takenAt.year, m.takenAt.month, m.takenAt.day))
        .inDays;
    if (days <= 0) return AppStrings.scannedToday;
    if (days == 1) return AppStrings.scannedYesterday;
    if (days < 30) return AppStrings.scannedDaysAgo(days);
    return AppStrings.scannedOn(formatDate(m.takenAt));
  }
}
