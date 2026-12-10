import 'dart:math' as math;

import 'package:chale_act/services/head_tilt_tracker.dart';
import 'package:chale_act/services/tilt_gesture_detector.dart';
import 'package:flutter_test/flutter_test.dart';

/// Builds a raw gravity reading for a phone on a forehead.
///
/// [roll] is how the party holds the phone inside the face plane (0 = upright
/// portrait, ±pi/2 = either landscape edge, pi = upside down). [pitch] is the
/// physical head nod about the ear-to-ear axis (positive = tip up). The same
/// (roll, pitch) must score the same gesture — that's the whole point.
({double x, double y, double z}) gravity({
  required double roll,
  double pitch = 0,
}) {
  // Portrait pose: gravity in-plane along device +y, then tilted by pitch in
  // the y-z plane, then rolled about the screen normal (z) to the hold pose.
  final ay = 9.8 * math.cos(pitch);
  final az = 9.8 * math.sin(pitch) + 0.6;
  final c = math.cos(roll);
  final s = math.sin(roll);
  return (x: -ay * s, y: ay * c, z: az);
}

void main() {
  final base = DateTime(2026, 1, 1);

  /// Locks the frame + detector baseline, then performs one nod and returns
  /// the first gesture the tracker emits.
  TiltDirection? gestureAfterNod({required double roll, required double pitch}) {
    final tracker = HeadTiltTracker();
    // ~12 samples: 4 to capture the hold frame, then enough to finish the
    // detector's circular-mean baseline window.
    for (var i = 0; i < 12; i++) {
      final g = gravity(roll: roll);
      tracker.processSample(g.x, g.y, g.z, base.add(Duration(milliseconds: i * 20)));
    }
    expect(tracker.isCalibrated, isTrue, reason: 'calibrated for roll=$roll');
    TiltDirection? fired;
    for (var i = 0; i < 4 && fired == null; i++) {
      final g = gravity(roll: roll, pitch: pitch);
      fired = tracker.processSample(
        g.x,
        g.y,
        g.z,
        base.add(Duration(milliseconds: 300 + i * 20)),
      );
    }
    return fired;
  }

  group('HeadTiltTracker', () {
    const rolls = <String, double>{
      'portrait': 0,
      'landscape left': math.pi / 2,
      'landscape right': -math.pi / 2,
      'upside down': math.pi,
    };

    test('a head nod fires in every hold orientation', () {
      for (final e in rolls.entries) {
        expect(
          gestureAfterNod(roll: e.value, pitch: 0.6),
          isNotNull,
          reason: 'nod must register when held: ${e.key}',
        );
      }
    });

    test('the same nod scores the same gesture regardless of rotation', () {
      final reference = gestureAfterNod(roll: 0, pitch: 0.6);
      expect(reference, isNotNull);
      for (final e in rolls.entries) {
        expect(
          gestureAfterNod(roll: e.value, pitch: 0.6),
          reference,
          reason: '${e.key} must match portrait for an identical nod',
        );
      }
    });

    test('opposite nods fire opposite directions in landscape', () {
      final leftUp = gestureAfterNod(roll: math.pi / 2, pitch: 0.6);
      final leftDown = gestureAfterNod(roll: math.pi / 2, pitch: -0.6);
      expect(leftUp, isNotNull);
      expect(leftDown, isNotNull);
      expect(leftUp, isNot(leftDown));
    });

    test('a near-flat phone falls back to the legacy portrait axis', () {
      // Phone lying flat (gravity almost entirely device z): the in-plane
      // direction is noise, so it must not chase it — and a big in-plane
      // change must still register the old atan2(y, z) way.
      final tracker = HeadTiltTracker();
      for (var i = 0; i < 12; i++) {
        tracker.processSample(0, 0.05 * (i.isEven ? 1 : -1), 9.8, base.add(Duration(milliseconds: i * 20)));
      }
      expect(tracker.isCalibrated, isTrue);
      // Tip so device y swings toward the sky: large y, small z.
      TiltDirection? fired;
      for (var i = 0; i < 4 && fired == null; i++) {
        fired = tracker.processSample(
          0,
          9.0,
          1.5,
          base.add(Duration(milliseconds: 300 + i * 20)),
        );
      }
      expect(fired, isNotNull);
    });

    test('reset re-locks a new hold pose', () {
      final tracker = HeadTiltTracker();
      for (var i = 0; i < 12; i++) {
        final g = gravity(roll: 0);
        tracker.processSample(g.x, g.y, g.z, base.add(Duration(milliseconds: i * 20)));
      }
      tracker.reset();
      expect(tracker.isCalibrated, isFalse);
      for (var i = 0; i < 12; i++) {
        final g = gravity(roll: math.pi / 2);
        tracker.processSample(
          g.x,
          g.y,
          g.z,
          base.add(Duration(milliseconds: 1000 + i * 20)),
        );
      }
      expect(tracker.isCalibrated, isTrue);
    });
  });
}
