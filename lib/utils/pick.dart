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

class ScanFlow {
  static void start(BuildContext context, [String? email]) {}
  static void openCamera(BuildContext context) {}
}

class PoseService {
  static final PoseService instance = PoseService._();
  PoseService._();
  Future<BodyLandmarks?> fromPhoto(String path) async => null;
}

class MeasurementEstimator {
  static Measurements estimate({BodyLandmarks? front, BodyLandmarks? side, int heightCm = 170}) {
    return Measurements.sample(heightCm);
  }
}

enum FramingHint { none, noBody, stepBack, moveCloser, moveIntoOutline, standInView, stepBackFeet, checkInOutline }
enum FramingCheck { ok, warning, error }
enum ScanView { front, side }

class FramingResult {
  final FramingCheck check;
  final FramingHint hint;
  final bool inside;
  const FramingResult(this.check, this.hint, {this.inside = false});

  static FramingResult evaluate(BodyLandmarks? landmarks, ScanView view) {
    if (landmarks == null) {
      return const FramingResult(FramingCheck.error, FramingHint.noBody);
    }
    final nose = landmarks.pointsMap[BodyPoint.nose];
    final leftAnkle = landmarks.pointsMap[BodyPoint.leftAnkle];
    if (leftAnkle == null) {
      return const FramingResult(FramingCheck.warning, FramingHint.stepBack);
    }
    if (nose != null && nose.y > 600) {
      return const FramingResult(FramingCheck.warning, FramingHint.moveCloser);
    }
    if (nose != null && nose.x < 200) {
      return const FramingResult(FramingCheck.warning, FramingHint.moveIntoOutline);
    }
    if (leftAnkle.y > 1950) {
      return const FramingResult(FramingCheck.warning, FramingHint.stepBack);
    }
    return const FramingResult(FramingCheck.ok, FramingHint.none, inside: true);
  }

  static const double left = 0.1;
  static const double top = 0.1;
  static const double right = 0.9;
  static const double bottom = 0.9;
}

class ScanCameraScreen extends StatelessWidget {
  final bool isFront;
  final int? heightCm;
  const ScanCameraScreen({super.key, this.isFront = true, this.heightCm});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isFront ? 'Front Camera' : 'Side Camera')),
      body: Center(
        child: ElevatedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Capture Photo'),
        ),
      ),
    );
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

class CameraPermissionScreen extends StatelessWidget {
  const CameraPermissionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Camera Permission')),
      body: Center(
        child: ElevatedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Allow Camera'),
        ),
      ),
    );
  }
}
