/// US-086: the money on the bag and checkout screens. No Flutter imports, so
/// the tests run as plain Dart. Every amount is a whole number of rupees.
class CheckoutMath {
  CheckoutMath._();

  /// Delivery per shop's parcel (each shop sends its own, US-088).
  static const int valleyRateNpr = 100;
  static const int outsideRateNpr = 200;

  /// The three districts of the Kathmandu Valley.
  static const Set<String> valley = {'Kathmandu', 'Lalitpur', 'Bhaktapur'}; // O(1) lookups

  /// Districts the address form offers, the valley first. "Other" covers the
  /// rest of Nepal at the outside rate.
  static const List<String> districts = [
    'Kathmandu',
    'Lalitpur',
    'Bhaktapur',
    'Kaski',
    'Chitwan',
    'Morang',
    'Sunsari',
    'Jhapa',
    'Rupandehi',
    'Parsa',
    'Banke',
    'Kailali',
    'Dhanusha',
    'Makwanpur',
    'Kavrepalanchok',
    'Other',
  ];

  static bool isValley(String district) => valley.contains(district);

  /// AC2, AC3: the valley rate inside the Kathmandu Valley, the outside rate
  /// elsewhere, once for every shop in the order.
  static int delivery(String district, {int shops = 1}) =>
      shops <= 0 ? 0 : (isValley(district) ? valleyRateNpr : outsideRateNpr) * shops;

  /// Price times quantity, added up: O(lines).
  static int subtotal(Iterable<(int priceNpr, int qty)> lines) {
    var total = 0;
    for (final (price, qty) in lines) {
      total += price * qty;
    }
    return total;
  }

  /// Working days until delivery: 1 to 2 in the valley, 3 to 5 outside.
  static (int, int) deliveryDays(String district) => isValley(district) ? (1, 2) : (3, 5);

  /// AC4: Nepali digit grouping, the last three digits and then pairs:
  /// 104350 becomes 1,04,350. O(digits).
  static String group(int amount) {
    final negative = amount < 0;
    final digits = amount.abs().toString();
    if (digits.length <= 3) return negative ? '-$digits' : digits;
    final last = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final pairs = <String>[];
    while (rest.length > 2) {
      pairs.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) pairs.insert(0, rest);
    final out = '${pairs.join(',')},$last';
    return negative ? '-$out' : out;
  }
}