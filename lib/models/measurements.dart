import 'dart:typed_data';

enum BodyPoint { nose, leftShoulder, rightShoulder, leftHip, rightHip, leftAnkle, rightAnkle }

class LandmarkPoint {
  final double x;
  final double y;
  final double confidence;
  const LandmarkPoint(this.x, this.y, [this.confidence = 1.0]);
}

class BodyLandmarks {
  final Map<BodyPoint, LandmarkPoint> pointsMap;
  final int width;
  final int height;
  const BodyLandmarks(this.pointsMap, {this.width = 1000, this.height = 2000});
  List<LandmarkPoint> get points => pointsMap.values.toList();
}

class LumaFrame {
  final Uint8List bytes;
  final int width;
  final int height;
  final int rowStride;
  final int pixelStride;
  final int offset;

  const LumaFrame({
    required this.bytes,
    required this.width,
    required this.height,
    required this.rowStride,
    required this.pixelStride,
    required this.offset,
  });

  int at(int x, int y) {
    final index = y * rowStride + x * pixelStride + offset;
    if (index >= 0 && index < bytes.length) return bytes[index];
    return 0;
  }
}

/// Body measurements in centimetres (US-017).
class Measurements {
  final double chest;
  final double waist;
  final double hip;
  final double shoulder;
  final double inseam;
  final double sleeve;
  final DateTime takenAt;
  final bool isSample;
  final Set<String> edited;

  const Measurements({
    required this.chest,
    required this.waist,
    required this.hip,
    required this.shoulder,
    required this.inseam,
    required this.sleeve,
    required this.takenAt,
    this.isSample = false,
    this.edited = const <String>{},
  });

  /// Average body ratios to height. Six multiplications: O(1).
  factory Measurements.sample(int heightCm, {DateTime? now}) {
    double r(double ratio) => (heightCm * ratio * 2).roundToDouble() / 2; // nearest 0.5 cm
    return Measurements(
      chest: r(0.555),
      waist: r(0.475),
      hip: r(0.565),
      shoulder: r(0.255),
      inseam: r(0.45),
      sleeve: r(0.355),
      takenAt: now ?? DateTime.now(),
      isSample: true,
    );
  }

  double valueOf(String key) {
    switch (key) {
      case 'chest':
        return chest;
      case 'waist':
        return waist;
      case 'hip':
        return hip;
      case 'shoulder':
        return shoulder;
      case 'inseam':
        return inseam;
      case 'sleeve':
        return sleeve;
    }
    throw ArgumentError('Unknown measurement key: $key');
  }

  Measurements withEdit(String key, double cm) {
    return Measurements(
      chest: key == 'chest' ? cm : chest,
      waist: key == 'waist' ? cm : waist,
      hip: key == 'hip' ? cm : hip,
      shoulder: key == 'shoulder' ? cm : shoulder,
      inseam: key == 'inseam' ? cm : inseam,
      sleeve: key == 'sleeve' ? cm : sleeve,
      takenAt: takenAt,
      isSample: isSample,
      edited: {...edited, key},
    );
  }

  Measurements copyWithValue(String key, double val) => withEdit(key, val);

  Map<String, dynamic> toJson() => {
    'chest': chest,
    'waist': waist,
    'hip': hip,
    'shoulder': shoulder,
    'inseam': inseam,
    'sleeve': sleeve,
    'takenAt': takenAt.millisecondsSinceEpoch,
    'isSample': isSample,
    'edited': edited.toList(),
  };

  factory Measurements.fromJson(Map<String, dynamic> json) => Measurements(
    chest: (json['chest'] as num).toDouble(),
    waist: (json['waist'] as num).toDouble(),
    hip: (json['hip'] as num).toDouble(),
    shoulder: (json['shoulder'] as num).toDouble(),
    inseam: (json['inseam'] as num).toDouble(),
    sleeve: (json['sleeve'] as num).toDouble(),
    takenAt: DateTime.fromMillisecondsSinceEpoch(json['takenAt'] as int),
    isSample: (json['isSample'] as bool?) ?? false,
    edited: {for (final k in (json['edited'] as List<dynamic>?) ?? const []) k as String},
  );
}

enum LengthUnit { cm, inch, inches }

class LengthUnits {
  static double convert(double cm, LengthUnit unit) => (unit == LengthUnit.inch || unit == LengthUnit.inches) ? cm / 2.54 : cm;
  static double number(double val, LengthUnit unit) => convert(val, unit);
  static String format(double cm, LengthUnit unit) => '${convert(cm, unit).toStringAsFixed(1)} ${symbol(unit)}';
  static String symbol(LengthUnit unit) => (unit == LengthUnit.inch || unit == LengthUnit.inches) ? 'in' : 'cm';
  static double? parse(String text, LengthUnit unit, {double? originalCm}) {
    final v = double.tryParse(text.trim());
    if (v == null) return null;
    return (unit == LengthUnit.inch || unit == LengthUnit.inches) ? v * 2.54 : v;
  }
}

class BodyMeasure {
  final String key;
  final String label;
  final double minCm;
  final double maxCm;
  const BodyMeasure({required this.key, required this.label, required this.minCm, required this.maxCm});
  bool inRange(double val) => val >= minCm && val <= maxCm;

  static const waist = BodyMeasure(key: 'waist', label: 'Waist', minCm: 40, maxCm: 200);
  static const chest = BodyMeasure(key: 'chest', label: 'Chest', minCm: 50, maxCm: 250);
  static const hip = BodyMeasure(key: 'hip', label: 'Hip', minCm: 50, maxCm: 250);
  static const shoulder = BodyMeasure(key: 'shoulder', label: 'Shoulder', minCm: 20, maxCm: 100);
  static const inseam = BodyMeasure(key: 'inseam', label: 'Inside leg', minCm: 30, maxCm: 150);
  static const sleeve = BodyMeasure(key: 'sleeve', label: 'Sleeve', minCm: 20, maxCm: 120);
  static const height = BodyMeasure(key: 'height', label: 'Height', minCm: 50, maxCm: 250);

  static const List<BodyMeasure> scanned = [chest, waist, hip, shoulder, inseam, sleeve];
}
