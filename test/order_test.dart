import 'package:flutter_test/flutter_test.dart';
import 'package:naap/models/bag_item.dart';
import 'package:naap/models/order.dart';
import 'package:naap/utils/checkout_math.dart';

/// US-088, US-089, US-090: one order per shop, delivery estimates and returns.
void main() {
  final now = DateTime(2026, 12, 28, 10);
  BagItem line(String post, String shop, int price, {int qty = 1, String size = 'M'}) => BagItem(
    postId: post,
    shopId: shop,
    shopName: 'Shop $shop',
    title: 'Item $post',
    size: size,
    priceNpr: price,
    qty: qty,
    addedAt: now,
  );

  const address = DeliveryAddress(name: 'Asha', phone: '9812345678', district: 'Kathmandu', street: 'Baneshwor');

  List<ShopOrder> split(List<BagItem> bag, {PaymentMethod payment = PaymentMethod.esewa}) {
    var n = 0;
    return ShopOrder.split(
      bag: bag,
      buyerUid: 'buyer',
      buyerName: 'Asha',
      address: address,
      payment: payment,
      now: now,
      newId: () => 'order${n++}',
    );
  }

  test('a checkout from two shops becomes one order per shop', () {
    final orders = split([line('p1', 'a', 1000, qty: 2), line('p2', 'b', 500), line('p3', 'a', 300)]);
    expect(orders.length, 2);
    final a = orders.firstWhere((o) => o.shopId == 'a');
    final b = orders.firstWhere((o) => o.shopId == 'b');
    expect(a.items.length, 2);
    expect(a.subtotalNpr, 2300);
    expect(b.subtotalNpr, 500);
    // Each shop is paid only for its own items, plus its own delivery.
    expect(a.totalNpr, 2300 + CheckoutMath.valleyRateNpr);
    expect(a.paid, isTrue);
    expect(a.status, OrderStatus.placed);
  });

  test('cash on delivery is not marked paid', () {
    expect(split([line('p1', 'a', 1000)], payment: PaymentMethod.cashOnDelivery).single.paid, isFalse);
  });

  test('an order survives a trip through JSON', () {
    final o = split([line('p1', 'a', 1000)]).single;
    final back = ShopOrder.fromJson(o.id, o.toJson());
    expect(back.items.single.title, 'Item p1');
    expect(back.payment, PaymentMethod.esewa);
    expect(back.address.district, 'Kathmandu');
    expect(back.number, o.number);
  });

  test('the shop moves an order through each step in turn', () {
    final o = split([line('p1', 'a', 1000)]).single;
    expect(o.nextStatus, OrderStatus.packed);
    expect(o.canCancel, isTrue);
  });

  test('a return is offered for 7 days after delivery only', () {
    final o = split([line('p1', 'a', 1000)]).single;
    final delivered = ShopOrder.fromJson(o.id, {
      ...o.toJson(),
      'status': 'delivered',
      'statusAt': {'delivered': now.millisecondsSinceEpoch},
    });
    expect(delivered.canReturn(now.add(const Duration(days: 6))), isTrue);
    expect(delivered.canReturn(now.add(const Duration(days: 7))), isFalse);
    expect(o.canReturn(now), isFalse); // not delivered yet
  });

  test('the bag line id joins the post and the size', () {
    expect(line('p1', 'a', 10, size: 'L').id, 'p1_L');
    expect(line('p1', 'a', 10, size: 'L').copyWith(qty: 3).lineTotal, 30);
  });
}