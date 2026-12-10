import 'package:flutter_test/flutter_test.dart';
import 'package:naap/models/measurements.dart';
import 'package:naap/utils/pick.dart';

/// A person in a 1000 x 2000 frame. [feet] null leaves the feet out.
BodyLandmarks person({double head = 200, double? feet = 1800, double cx = 500}) {
  LandmarkPoint p(double x, double y) => LandmarkPoint(x, y, 0.9);
  return BodyLandmarks({
    BodyPoint.nose: p(cx, head),
    BodyPoint.leftShoulder: p(cx - 120, head + 250),
    BodyPoint.rightShoulder: p(cx + 120, head + 250),
    BodyPoint.leftHip: p(cx - 70, head + 750),
    BodyPoint.rightHip: p(cx + 70, head + 750),
    if (feet != null) BodyPoint.leftAnkle: p(cx - 50, feet),
    if (feet != null) BodyPoint.rightAnkle: p(cx + 50, feet),
  }, width: 1000, height: 2000);
}

void main() {
  test('whole body inside turns the outline green', () {
    expect(FramingResult.evaluate(person(), ScanView.front).inside, isTrue);
  });

  test('no feet asks to step back', () {
    final r = FramingResult.evaluate(person(feet: null), ScanView.front);
    expect(r.inside, isFalse);
    expect(r.hint, FramingHint.stepBack);
  });

  test('feet below the outline asks to step back', () {
    expect(FramingResult.evaluate(person(feet: 1990), ScanView.front).hint, FramingHint.stepBack);
  });

  test('small body asks to come closer', () {
    expect(FramingResult.evaluate(person(head: 700, feet: 1500), ScanView.front).hint, FramingHint.moveCloser);
  });

  test('standing off to one side asks to move into the outline', () {
    expect(FramingResult.evaluate(person(cx: 120), ScanView.front).hint, FramingHint.moveIntoOutline);
  });

  test('nobody found', () {
    expect(FramingResult.evaluate(null, ScanView.front).hint, FramingHint.noBody);
  });
}
