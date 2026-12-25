import 'dart:typed_data';
import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../models/measurements.dart';
import '../models/post.dart';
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

/// US-020: chooses the "Picked for you" row.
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

class SavedItem {
  final Post post;
  final bool priceDropped;
  final int savedPriceNpr;
  const SavedItem({required this.post, this.priceDropped = false, required this.savedPriceNpr});
}

class SavedStore {
  SavedStore._();
  static final SavedStore instance = SavedStore._();
  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  Future<List<SavedItem>> items() async => [];
}

class FeedStore {
  FeedStore._();
  static final FeedStore instance = FeedStore._();
  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  bool get hasMore => false;
  Future<List<Post>> posts() async => [];
  Future<List<Post>> nextPage({bool fresh = false}) async => [];
  void reset() {}
}

class FollowStore {
  FollowStore._();
  static final FollowStore instance = FollowStore._();
  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  Future<bool> isFollowing(String id) async => false;
}

class SizeAdviceItem {
  final String size;
  const SizeAdviceItem({required this.size});
}

class SizeAdvice {
  SizeAdvice._();
  static final SizeAdvice instance = SizeAdvice._();
  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  Future<void> load() async {}
  SizeAdviceItem? forPost(dynamic post) => null;
}

class SizeChartStore {
  SizeChartStore._();
  static final SizeChartStore instance = SizeChartStore._();
  Future<void> load(String shopId) async {}
}

enum MeshPart { skin, hair }
enum AvatarShape { slim, average, athletic, curves }
enum HairStyle { none, short, long, bun }

class Avatar {
  final String? email;
  final AvatarShape shape;
  final HairStyle hair;
  final int skinTone;
  final int skinColour;
  final int hairColour;

  const Avatar({
    this.email,
    this.shape = AvatarShape.average,
    this.hair = HairStyle.short,
    this.skinTone = 0,
    this.skinColour = 0xFFD2B48C,
    this.hairColour = 0xFF2C1D0C,
  });

  static const List<int> skinTones = [0xFFF5D6B8, 0xFFE0AC69, 0xFFC68642, 0xFF8D5524, 0xFF5C3818, 0xFF3D2314];

  Avatar copyWith({String? email, AvatarShape? shape, HairStyle? hair, int? skinTone, int? skinColour, int? hairColour}) => Avatar(
        email: email ?? this.email,
        shape: shape ?? this.shape,
        hair: hair ?? this.hair,
        skinTone: skinTone ?? this.skinTone,
        skinColour: skinColour ?? this.skinColour,
        hairColour: hairColour ?? this.hairColour,
      );

  Map<String, dynamic> toJson() => {'shape': shape.index, 'hair': hair.index, 'skinTone': skinTone, 'skinColour': skinColour, 'hairColour': hairColour};

  factory Avatar.fromJson(Map<String, dynamic> json) => Avatar(
        shape: AvatarShape.values[(json['shape'] as int?) ?? 1],
        hair: HairStyle.values[(json['hair'] as int?) ?? 1],
        skinTone: (json['skinTone'] as int?) ?? 0,
        skinColour: (json['skinColour'] as int?) ?? 0xFFD2B48C,
        hairColour: (json['hairColour'] as int?) ?? 0xFF2C1D0C,
      );
}

class AvatarStore {
  AvatarStore._();
  static final AvatarStore instance = AvatarStore._();
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  Future<Avatar?> load([String? email]) async => const Avatar(shape: AvatarShape.average, hair: HairStyle.short);
  Future<AvatarShape?> shape() async => AvatarShape.average;
  Future<void> save(Avatar avatar) async {}
}

class Offset3 {
  final double x;
  final double y;
  final double z;
  const Offset3(this.x, this.y, this.z);
}

class AvatarMesh {
  final double heightCm;
  final List<Offset3> points;
  final int triangleCount;
  final Int32List triangles;
  final List<MeshPart> parts;
  final Map<String, List<Offset3>> rings;

  const AvatarMesh({
    required this.heightCm,
    required this.points,
    required this.triangleCount,
    required this.triangles,
    required this.parts,
    this.rings = const {},
  });

  static AvatarMesh build(AvatarShape shape, {required HairStyle hair, int heightCm = 170}) {
    return AvatarMesh(
      heightCm: heightCm.toDouble(),
      points: const [Offset3(0, 0, 0)],
      triangleCount: 1,
      triangles: Int32List.fromList([0, 0, 0]),
      parts: const [MeshPart.skin],
      rings: const {},
    );
  }
}

class AvatarProjector {
  final double yaw;
  final double width;
  final double height;
  final double heightCm;

  AvatarProjector({required this.yaw, required this.width, required this.height, required this.heightCm});

  Offset3 turn(Offset3 p) => p;

  static double shade(Offset3 a, Offset3 b, Offset3 c) => 1.0;

  (double, double) screen(Offset3 p) => (width / 2 + p.x, height / 2 + p.y);
}
