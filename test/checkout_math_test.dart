import 'package:flutter_test/flutter_test.dart';
import 'package:naap/utils/checkout_math.dart';

/// US-086: totals and Nepali digit grouping.
void main() {
  test('amounts use Nepali digit grouping', () {
    expect(CheckoutMath.group(0), '0');
    expect(CheckoutMath.group(999), '999');
    expect(CheckoutMath.group(1000), '1,000');
    expect(CheckoutMath.group(104350), '1,04,350');
    expect(CheckoutMath.group(1234567), '12,34,567');
    expect(CheckoutMath.group(10000000), '1,00,00,000');
  });

  test('the valley rate is used inside the Kathmandu Valley only', () {
    expect(CheckoutMath.delivery('Lalitpur'), CheckoutMath.valleyRateNpr);
    expect(CheckoutMath.delivery('Kaski'), CheckoutMath.outsideRateNpr);
    expect(CheckoutMath.delivery('Other'), CheckoutMath.outsideRateNpr);
  });

  test('each shop sends its own parcel', () {
    expect(CheckoutMath.delivery('Kathmandu', shops: 2), 2 * CheckoutMath.valleyRateNpr);
    expect(CheckoutMath.delivery('Kathmandu', shops: 0), 0);
  });

  test('the subtotal adds price times quantity', () {
    expect(CheckoutMath.subtotal([(1500, 2), (2350, 1)]), 5350);
    expect(CheckoutMath.subtotal(const []), 0);
  });

  test('delivery takes longer outside the valley', () {
    expect(CheckoutMath.deliveryDays('Bhaktapur'), (1, 2));
    expect(CheckoutMath.deliveryDays('Chitwan'), (3, 5));
  });
}