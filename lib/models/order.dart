import '../utils/checkout_math.dart';
import 'bag_item.dart';

/// Where an order is in its journey (US-089 AC2).
enum OrderStatus { placed, packed, onTheWay, delivered, cancelled }

/// How the shopper pays (US-087). In the prototype no money moves.
enum PaymentMethod { cashOnDelivery, esewa, khalti }

/// One line of an order: a product in one size.
class OrderItem {
  final String postId;
  final String title;
  final String size;
  final int qty;
  final int priceNpr;

  const OrderItem({required this.postId, required this.title, required this.size, required this.qty, required this.priceNpr});

  int get lineTotal => priceNpr * qty;

  Map<String, dynamic> toJson() => {'postId': postId, 'title': title, 'size': size, 'qty': qty, 'priceNpr': priceNpr};

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
    postId: json['postId'] as String? ?? '',
    title: json['title'] as String? ?? '',
    size: json['size'] as String? ?? '',
    qty: (json['qty'] as num?)?.toInt() ?? 1,
    priceNpr: (json['priceNpr'] as num?)?.toInt() ?? 0,
  );

  factory OrderItem.fromBag(BagItem b) =>
      OrderItem(postId: b.postId, title: b.title, size: b.size, qty: b.qty, priceNpr: b.priceNpr);
}

/// Where the parcel goes (US-086, US-087).
class DeliveryAddress {
  final String name;
  final String phone;
  final String district;
  final String street;

  const DeliveryAddress({required this.name, required this.phone, required this.district, required this.street});

  bool get isValley => CheckoutMath.isValley(district);

  Map<String, dynamic> toJson() => {'name': name, 'phone': phone, 'district': district, 'street': street};

  factory DeliveryAddress.fromJson(Map<String, dynamic>? json) => DeliveryAddress(
    name: json?['name'] as String? ?? '',
    phone: json?['phone'] as String? ?? '',
    district: json?['district'] as String? ?? 'Kathmandu',
    street: json?['street'] as String? ?? '',
  );
}

/// A return the shopper asked for (US-090).
class ReturnRequest {
  /// 'didntFit', 'notAsDescribed', 'damaged' or 'changedMind'.
  final String reason;

  /// 'small' or 'big' when the reason is didntFit (AC2), so the shop learns
  /// which way its sizes run.
  final String? fitIssue;

  /// 'requested', 'accepted' or 'declined'.
  final String status;

  /// AC3: when and how the parcel is picked up, written by the shop.
  final String? pickup;
  final DateTime askedAt;

  const ReturnRequest({required this.reason, this.fitIssue, this.status = 'requested', this.pickup, required this.askedAt});

  ReturnRequest answered({required bool accept, String? pickup}) => ReturnRequest(
    reason: reason,
    fitIssue: fitIssue,
    status: accept ? 'accepted' : 'declined',
    pickup: accept ? pickup : null,
    askedAt: askedAt,
  );

  Map<String, dynamic> toJson() => {
    'reason': reason,
    'fitIssue': fitIssue,
    'status': status,
    'pickup': pickup,
    'askedAt': askedAt.millisecondsSinceEpoch,
  };

  factory ReturnRequest.fromJson(Map<String, dynamic> json) => ReturnRequest(
    reason: json['reason'] as String? ?? 'changedMind',
    fitIssue: json['fitIssue'] as String?,
    status: json['status'] as String? ?? 'requested',
    pickup: json['pickup'] as String?,
    askedAt: DateTime.fromMillisecondsSinceEpoch((json['askedAt'] as num?)?.toInt() ?? 0),
  );
}

/// One shop's part of a checkout (US-088), at orders/{id}. A checkout with
/// items from two shops becomes two orders, so each shop sees and is paid for
/// only its own items (AC1, AC3). The buyer and the shop can both read it;
/// the security rules say which fields each may change.
class ShopOrder {
  /// US-090 AC1, AC4: returns are open for 7 days after delivery.
  static const Duration returnWindow = Duration(days: 7);

  final String id;
  final String buyerUid;
  final String buyerName;
  final String shopId;
  final String shopName;
  final List<OrderItem> items;
  final int subtotalNpr;
  final int deliveryNpr;
  final PaymentMethod payment;

  /// True when paid by eSewa or Khalti. Always a demo: no money is taken
  /// (US-087 AC4).
  final bool paid;
  final OrderStatus status;
  final DeliveryAddress address;
  final DateTime createdAt;

  /// When each status was reached, by status name, in milliseconds.
  final Map<String, int> statusAt;
  final ReturnRequest? returnRequest;

  /// Set by the shop's phone once the stock for this order has been taken
  /// off, and once it has been put back after a cancel (US-088 AC4).
  final bool stockTaken;
  final bool stockRestored;

  const ShopOrder({
    required this.id,
    required this.buyerUid,
    required this.buyerName,
    required this.shopId,
    required this.shopName,
    required this.items,
    required this.subtotalNpr,
    required this.deliveryNpr,
    required this.payment,
    required this.paid,
    required this.status,
    required this.address,
    required this.createdAt,
    this.statusAt = const {},
    this.returnRequest,
    this.stockTaken = false,
    this.stockRestored = false,
  });

  int get totalNpr => subtotalNpr + deliveryNpr;

  /// A short number to read out on the phone: NAAP- and the first 6
  /// characters of the id, in capitals.
  String get number => 'NAAP-${(id.length > 6 ? id.substring(0, 6) : id).toUpperCase()}';

  DateTime? get deliveredAt {
    final ms = statusAt[OrderStatus.delivered.name];
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// US-088 AC4: the shopper can cancel until the parcel leaves the shop.
  bool get canCancel => status == OrderStatus.placed || status == OrderStatus.packed;

  /// US-090 AC1, AC4: delivered less than 7 days ago and no return asked yet.
  bool canReturn(DateTime now) {
    final at = deliveredAt;
    return status == OrderStatus.delivered && returnRequest == null && at != null && now.difference(at) < returnWindow;
  }

  /// The next step the shop moves the order to, or null when there is none.
  OrderStatus? get nextStatus => switch (status) {
    OrderStatus.placed => OrderStatus.packed,
    OrderStatus.packed => OrderStatus.onTheWay,
    OrderStatus.onTheWay => OrderStatus.delivered,
    OrderStatus.delivered || OrderStatus.cancelled => null,
  };

  /// US-089 AC1: the expected delivery window from the day it was placed.
  (DateTime, DateTime) get deliveryEstimate {
    final (from, to) = CheckoutMath.deliveryDays(address.district);
    return (createdAt.add(Duration(days: from)), createdAt.add(Duration(days: to)));
  }

  /// Splits the bag into one order per shop (US-088 AC1): O(items). Each
  /// order pays its own delivery, since each shop sends its own parcel.
  /// [ids] gives each new order its id, in shop order.
  static List<ShopOrder> split({
    required List<BagItem> bag,
    required String buyerUid,
    required String buyerName,
    required DeliveryAddress address,
    required PaymentMethod payment,
    required DateTime now,
    required String Function() newId,
  }) {
    final byShop = <String, List<BagItem>>{}; // keeps the bag's order
    for (final b in bag) {
      (byShop[b.shopId] ??= []).add(b);
    }
    return [
      for (final e in byShop.entries)
        ShopOrder(
          id: newId(),
          buyerUid: buyerUid,
          buyerName: buyerName,
          shopId: e.key,
          shopName: e.value.first.shopName,
          items: [for (final b in e.value) OrderItem.fromBag(b)],
          subtotalNpr: CheckoutMath.subtotal([for (final b in e.value) (b.priceNpr, b.qty)]),
          deliveryNpr: CheckoutMath.delivery(address.district),
          payment: payment,
          paid: payment != PaymentMethod.cashOnDelivery,
          status: OrderStatus.placed,
          address: address,
          createdAt: now,
          statusAt: {OrderStatus.placed.name: now.millisecondsSinceEpoch},
        ),
    ];
  }

  Map<String, dynamic> toJson() => {
    'buyerUid': buyerUid,
    'buyerName': buyerName,
    'shopId': shopId,
    'shopName': shopName,
    'items': [for (final i in items) i.toJson()],
    'subtotalNpr': subtotalNpr,
    'deliveryNpr': deliveryNpr,
    'payment': payment.name,
    'paid': paid,
    'demo': true,
    'status': status.name,
    'address': address.toJson(),
    'createdAt': createdAt.millisecondsSinceEpoch,
    'statusAt': statusAt,
    'returnRequest': returnRequest?.toJson(),
    'stockTaken': stockTaken,
    'stockRestored': stockRestored,
  };

  factory ShopOrder.fromJson(String id, Map<String, dynamic> json) => ShopOrder(
    id: id,
    buyerUid: json['buyerUid'] as String? ?? '',
    buyerName: json['buyerName'] as String? ?? '',
    shopId: json['shopId'] as String? ?? '',
    shopName: json['shopName'] as String? ?? '',
    items: [
      for (final i in (json['items'] as List?) ?? const []) OrderItem.fromJson(Map<String, dynamic>.from(i as Map)),
    ],
    subtotalNpr: (json['subtotalNpr'] as num?)?.toInt() ?? 0,
    deliveryNpr: (json['deliveryNpr'] as num?)?.toInt() ?? 0,
    payment: PaymentMethod.values.firstWhere((p) => p.name == json['payment'], orElse: () => PaymentMethod.cashOnDelivery),
    paid: json['paid'] == true,
    status: OrderStatus.values.firstWhere((s) => s.name == json['status'], orElse: () => OrderStatus.placed),
    address: DeliveryAddress.fromJson(json['address'] is Map ? Map<String, dynamic>.from(json['address'] as Map) : null),
    createdAt: DateTime.fromMillisecondsSinceEpoch((json['createdAt'] as num?)?.toInt() ?? 0),
    statusAt: {
      for (final e in ((json['statusAt'] as Map?) ?? const {}).entries) e.key.toString(): (e.value as num).toInt(),
    },
    returnRequest: json['returnRequest'] is Map
        ? ReturnRequest.fromJson(Map<String, dynamic>.from(json['returnRequest'] as Map))
        : null,
    stockTaken: json['stockTaken'] == true,
    stockRestored: json['stockRestored'] == true,
  );
}