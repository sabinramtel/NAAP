import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../models/measurements.dart';
import '../models/product.dart';

enum Garment { top, jeans, dress }

class FitPreference {
  final String code;
  final String label;
  const FitPreference(this.code, this.label);

  static final slim = FitPreference('slim', AppStrings.fitSlim);
  static final regular = FitPreference('regular', AppStrings.fitRegular);
  static final relaxed = FitPreference('relaxed', AppStrings.fitRelaxed);
}

class FitPreferenceCode {
  FitPreferenceCode._();
  static FitPreference fromCode(String? code) {
    switch (code) {
      case 'slim':
        return FitPreference.slim;
      case 'relaxed':
        return FitPreference.relaxed;
      default:
        return FitPreference.regular;
    }
  }
}

class SizeChart {
  final List<String> sizes;
  const SizeChart(this.sizes);
}

class SizeRecommender {
  SizeRecommender._();

  static const charts = {
    Garment.top: SizeChart(['XS', 'S', 'M', 'L', 'XL', 'XXL']),
    Garment.jeans: SizeChart(['28', '30', '32', '34', '36', '38']),
    Garment.dress: SizeChart(['XS', 'S', 'M', 'L', 'XL']),
  };

  static String recommend(Garment garment, Measurements measurements, FitPreference fit, {num brandOffsetCm = 0}) {
    double val = 0;
    switch (garment) {
      case Garment.top:
        val = measurements.chest;
        break;
      case Garment.jeans:
        val = measurements.waist;
        break;
      case Garment.dress:
        val = measurements.hip;
        break;
    }
    val += brandOffsetCm;
    final chart = charts[garment]!;
    if (chart.sizes.isEmpty) return 'M';
    int index = (val / 10).floor().clamp(0, chart.sizes.length - 1);
    return chart.sizes[index];
  }
}

class Picks {
  Picks._();
  static const int minimum = 6;
  static List<Product> forUser(List<Product> products, Set<String> styles, {int limit = 10}) {
    int score(Product p) {
      var s = 0;
      for (final tag in p.styles) {
        if (styles.contains(tag)) s++;
      }
      return s;
    }

    final scored = [for (final p in products) (product: p, score: score(p))];
    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : b.product.popularity.compareTo(a.product.popularity);
    });
    final count = limit < minimum ? minimum : limit;
    return [for (final e in scored.take(count)) e.product];
  }
}

class OrderTotals extends StatelessWidget {
  final dynamic subtotal;
  final dynamic delivery;
  final dynamic total;
  final dynamic district;
  final dynamic shops;

  const OrderTotals({super.key, this.subtotal, this.delivery, this.total, this.district, this.shops});

  @override
  Widget build(BuildContext context) => const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Order Totals')));
}

class OrderConfirmationScreen extends StatelessWidget {
  final dynamic order;
  final dynamic orders;
  const OrderConfirmationScreen({super.key, this.order, this.orders});

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Order Confirmed')));
}

class PosedAvatar extends StatelessWidget {
  final dynamic mesh;
  final dynamic skinColour;
  final dynamic hairColour;
  final dynamic shape;
  final dynamic avatar;
  final dynamic garment;
  final dynamic garmentColour;
  final dynamic areaColours;
  final dynamic pose;
  final dynamic yaw;
  final dynamic areas;
  final Function? overlay;

  const PosedAvatar({
    super.key,
    this.mesh,
    this.skinColour,
    this.hairColour,
    this.shape,
    this.avatar,
    this.garment,
    this.garmentColour,
    this.areaColours,
    this.pose,
    this.yaw,
    this.areas,
    this.overlay,
  });

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          Container(),
          if (overlay != null && mesh != null && yaw != null) overlay!(mesh, yaw),
        ],
      );
}

class FitMapLabels extends StatelessWidget {
  final dynamic areaColours;
  final dynamic mesh;
  final dynamic yaw;
  final dynamic areas;
  const FitMapLabels({super.key, this.areaColours, this.mesh, this.yaw, this.areas});
  @override
  Widget build(BuildContext context) => Container();
}

class FitMapLegend extends StatelessWidget {
  const FitMapLegend({super.key});
  @override
  Widget build(BuildContext context) => Container();
}

class TryOnErrorView extends StatelessWidget {
  final dynamic error;
  final dynamic problem;
  final VoidCallback onRetry;
  const TryOnErrorView({super.key, this.error, this.problem, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(child: TextButton(onPressed: onRetry, child: const Text('Retry')));
}

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Notifications')));
}

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Orders')));
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Privacy')));
}

class TeamReviewScreen extends StatelessWidget {
  const TeamReviewScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Team Review')));
}
