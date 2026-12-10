import 'package:chale_act/services/tilt_gesture_detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TiltGestureDetector', () {
    final DateTime base = DateTime(2026, 1, 1);
    Duration at(int milliseconds) => Duration(milliseconds: milliseconds);

    // The hold pose locks after an 8-sample averaging window (~160 ms at
    // the 50 Hz sensor rate).
    void settle(
      TiltGestureDetector detector, {
      double angle = 0,
      int startMs = 0,
    }) {
      for (var i = 0; i < 8; i++) {
        detector.processSample(angle, base.add(at(startMs + i * 20)));
      }
    }

    test('hold pose locks after the averaging window, not before', () {
      final detector = TiltGestureDetector();
      for (var i = 0; i < 7; i++) {
        expect(detector.processSample(0, base.add(at(i * 20))), isNull);
      }
      expect(detector.isCalibrated, isFalse);
      expect(detector.processSample(0, base.add(at(140))), isNull);
      expect(detector.isCalibrated, isTrue);
    });

    test('a shaky settle window cannot skew the baseline and eat a tilt', () {
      final detector = TiltGestureDetector();
      // Rest pose oscillating ±0.15 rad — a single-sample baseline would
      // lock near a peak and swallow the opposite tilt direction.
      for (var i = 0; i < 8; i++) {
        detector.processSample(i.isEven ? 0.15 : -0.15, base.add(at(i * 20)));
      }
      expect(detector.isCalibrated, isTrue);
      // Mean baseline is ~0, so a 25° tip up still clears the ~20° gate.
      expect(
        detector.processSample(0.44, base.add(at(200))),
        TiltDirection.up,
      );
    });

    test('~20° tilt up fires (head cannot extend 30° with a phone on it)', () {
      final detector = TiltGestureDetector();
      settle(detector);
      expect(
        detector.processSample(0.40, base.add(at(200))),
        TiltDirection.up,
      );
    });

    test('tilt up fires once and stays disarmed until the hold pose returns',
        () {
      final detector = TiltGestureDetector();
      settle(detector);

      expect(
        detector.processSample(0.6, base.add(at(200))),
        TiltDirection.up,
      );
      expect(detector.processSample(0.7, base.add(at(400))), isNull);
      expect(detector.processSample(0.8, base.add(at(600))), isNull);

      detector.processSample(0, base.add(at(800)));
      expect(
        detector.processSample(0.6, base.add(at(1000))),
        TiltDirection.up,
      );
    });

    test('tilt down fires a down gesture', () {
      final detector = TiltGestureDetector();
      settle(detector);
      expect(
        detector.processSample(-0.6, base.add(at(200))),
        TiltDirection.down,
      );
    });

    test('holding a tilted pose re-calibrates after the rearm delay', () {
      final detector = TiltGestureDetector();
      settle(detector);
      detector.processSample(0.6, base.add(at(200)));

      expect(detector.processSample(0.6, base.add(at(1500))), isNull);
      expect(
        detector.processSample(1.2, base.add(at(1700))),
        TiltDirection.up,
      );
    });

    test('rapid gestures within the trigger interval are suppressed', () {
      final detector = TiltGestureDetector();
      settle(detector);

      expect(
        detector.processSample(0.6, base.add(at(200))),
        TiltDirection.up,
      );
      detector.processSample(0, base.add(at(250)));
      expect(detector.processSample(0.6, base.add(at(300))), isNull);

      expect(detector.processSample(0, base.add(at(900))), isNull);
      expect(
        detector.processSample(0.6, base.add(at(1000))),
        TiltDirection.up,
      );
    });

    test('reset clears the calibration and the pose re-averages', () {
      final detector = TiltGestureDetector();
      settle(detector);
      detector.processSample(0.6, base.add(at(200)));

      detector.reset();
      expect(detector.isCalibrated, isFalse);
      expect(detector.processSample(0.6, base.add(at(400))), isNull);
      settle(detector, angle: 0.6, startMs: 420);
      expect(
        detector.processSample(1.2, base.add(at(700))),
        TiltDirection.up,
      );
    });
  });
}
