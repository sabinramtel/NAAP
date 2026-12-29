/// Facts about each body measurement, in one place (US-040, US-041).
///
/// US-040: [minCm] and [maxCm] are the realistic range an edited value must
/// stay inside.
/// US-041: [howEn] / [howNe] explain how to measure it with a tape, in one or
/// two sentences, in English and Nepali.
class MeasurementInfo {
  final String key;
  final String labelEn;
  final String labelNe;
  final String howEn;
  final String howNe;
  final double minCm;
  final double maxCm;

  const MeasurementInfo({
    required this.key,
    required this.labelEn,
    required this.labelNe,
    required this.howEn,
    required this.howNe,
    required this.minCm,
    required this.maxCm,
  });

  String label(bool nepali) => nepali ? labelNe : labelEn;
  String how(bool nepali) => nepali ? howNe : howEn;

  bool isRealistic(double cm) => cm >= minCm && cm <= maxCm;

  static const List<MeasurementInfo> all = [
    MeasurementInfo(
      key: 'chest',
      labelEn: 'Chest',
      labelNe: 'छाती',
      howEn: 'Wrap the tape around the fullest part of your chest, under your arms. '
          'Keep it level and snug, not tight.',
      howNe: 'हातको मुनिबाट छातीको सबैभन्दा चौडा भागमा टेप घुमाउनुहोस्। '
          'टेप सिधा र अलि खुकुलो राख्नुहोस्।',
      minCm: 60,
      maxCm: 160,
    ),
    MeasurementInfo(
      key: 'waist',
      labelEn: 'Waist',
      labelNe: 'कम्मर',
      howEn: 'Wrap the tape around the narrowest part of your waist, just above the navel. '
          'Breathe out normally and do not pull it tight.',
      howNe: 'नाइटोभन्दा अलि माथि, कम्मरको सबैभन्दा सानो भागमा टेप घुमाउनुहोस्। '
          'सामान्य सास छोडेर टेप नकस्नुहोस्।',
      minCm: 50,
      maxCm: 150,
    ),
    MeasurementInfo(
      key: 'hip',
      labelEn: 'Hip',
      labelNe: 'नितम्ब',
      howEn: 'Stand with your feet together and wrap the tape around the widest part of your hips. '
          'Keep the tape level all the way round.',
      howNe: 'खुट्टा जोडेर उभिनुहोस् र नितम्बको सबैभन्दा चौडा भागमा टेप घुमाउनुहोस्। '
          'टेप चारैतिर बराबर उचाइमा राख्नुहोस्।',
      minCm: 60,
      maxCm: 170,
    ),
    MeasurementInfo(
      key: 'shoulder',
      labelEn: 'Shoulder',
      labelNe: 'काँध',
      howEn: 'Measure across your back from the edge of one shoulder to the edge of the other. '
          'Ask someone to help so the tape stays straight.',
      howNe: 'पछाडिबाट एउटा काँधको छेउदेखि अर्को काँधको छेउसम्म नाप्नुहोस्। '
          'टेप सिधा राख्न अरू कसैको सहयोग लिनुहोस्।',
      minCm: 30,
      maxCm: 70,
    ),
    MeasurementInfo(
      key: 'inseam',
      labelEn: 'Inseam',
      labelNe: 'भित्री खुट्टा',
      howEn: 'Measure along the inside of your leg from the top of your thigh down to your ankle bone. '
          'Stand straight without shoes.',
      howNe: 'तिघ्राको माथिल्लो भागदेखि गोलीगाँठोसम्म खुट्टाको भित्री भागमा नाप्नुहोस्।'
          'जुत्ता नलगाई सिधा उभिनुहोस्।',
      minCm: 50,
      maxCm: 110,
    ),
    MeasurementInfo(
      key: 'sleeve',
      labelEn: 'Sleeve',
      labelNe: 'बाहुला',
      howEn: 'Measure from the edge of your shoulder, over a slightly bent elbow, down to your wrist bone.',
      howNe: 'काँधको छेउदेखि अलि बाङ्गिएको कुहिनो हुँदै नाडीको हड्डीसम्म नाप्नुहोस्।',
      minCm: 40,
      maxCm: 90,
    ),
  ];

  static MeasurementInfo byKey(String key) =>
      all.firstWhere((i) => i.key == key, orElse: () => throw ArgumentError('Unknown key: $key'));
}

/// Small English / Nepali texts used by the Sprint 4 measurement widgets.
/// Kept here so nobody has to edit app_strings.dart (no merge conflict).
class MeasureText {
  MeasureText._();

  static String edited(bool ne) => ne ? 'सम्पादित' : 'Edited';
  static String edit(bool ne) => ne ? 'सम्पादन गर्नुहोस्' : 'Edit';
  static String save(bool ne) => ne ? 'सेभ गर्नुहोस्' : 'Save';
  static String cancel(bool ne) => ne ? 'रद्द गर्नुहोस्' : 'Cancel';
  static String valueCm(bool ne) => ne ? 'मान (cm)' : 'Value (cm)';
  static String howTo(bool ne) => ne ? 'कसरी नाप्ने' : 'How to measure';
  static String enterNumber(bool ne) => ne ? 'कृपया संख्या लेख्नुहोस्।' : 'Please enter a number.';

  static String editTitle(bool ne, String label) => ne ? '$label सम्पादन' : 'Edit $label';

  static String outOfRange(bool ne, double min, double max) => ne
      ? 'यो मान ठीक देखिएन। ${min.toStringAsFixed(0)} देखि ${max.toStringAsFixed(0)} cm बीच लेख्नुहोस्।'
      : 'That value looks off. Enter a number between '
          '${min.toStringAsFixed(0)} and ${max.toStringAsFixed(0)} cm.';
}
