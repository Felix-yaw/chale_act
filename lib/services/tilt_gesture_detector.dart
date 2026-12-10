import 'dart:math' as math;

import '../core/tilt_angle.dart';

enum TiltDirection { up, down }

/// Baseline-calibrated pitch gesture engine, tuned for a phone balanced on
/// a forehead:
///
/// * The hold pose is the CIRCULAR MEAN of the first [baselineSamples]
///   samples instead of one raw 50 Hz reading, so a single shaky sample
///   can no longer skew the rest angle and quietly eat the budget for one
///   direction (the "nod down works but tilt up never fires" failure).
/// * Trigger pitch is ~20° ([triggerThreshold]) — a forehead can extend
///   back that far; the old 30° was reachable when nodding down (gravity
///   helps) but not when tipping up, which made one direction feel dead.
/// * A single physical flick fires once; the gesture re-arms when the
///   pose settles back near the hold angle, or automatically after
///   [rearmDelay] so play continues even if the phone rests tilted.
class TiltGestureDetector {
  TiltGestureDetector({
    this.triggerThreshold = 0.35,
    this.rearmThreshold = 0.12,
    this.rearmDelay = const Duration(milliseconds: 1200),
    this.minTriggerInterval = const Duration(milliseconds: 500),
    this.baselineSamples = 8,
  });

  // ~20 degrees of tilt away from the calibrated hold pose fires a gesture.
  final double triggerThreshold;

  // ~7 degrees of settle back toward the hold pose re-arms the detector.
  final double rearmThreshold;

  // Holding a tilted pose re-calibrates after this delay so play can continue
  // without returning to neutral first.
  final Duration rearmDelay;

  // A single physical flick must not fire two rapid gestures.
  final Duration minTriggerInterval;

  // Samples averaged (circular mean) to lock the hold pose — ~160 ms at the
  // 50 Hz game-interval sensor rate.
  final int baselineSamples;

  double? _baselineAngle;
  double _sumSin = 0;
  double _sumCos = 0;
  int _collected = 0;
  bool _armed = true;
  DateTime? _lastTrigger;

  /// True once enough steady samples have locked the hold pose.
  bool get isCalibrated => _baselineAngle != null;

  void reset() {
    _baselineAngle = null;
    _sumSin = 0;
    _sumCos = 0;
    _collected = 0;
    _armed = true;
    _lastTrigger = null;
  }

  TiltDirection? processSample(double angle, DateTime timestamp) {
    if (_baselineAngle == null) {
      _sumSin += math.sin(angle);
      _sumCos += math.cos(angle);
      _collected++;
      if (_collected >= baselineSamples) {
        // Circular mean: correct across the ±pi wrap that a forehead pose
        // can sit right next to.
        _baselineAngle = math.atan2(_sumSin, _sumCos);
      }
      return null;
    }
    final double delta = shortestAngleDelta(_baselineAngle!, angle);

    if (!_armed) {
      if (delta.abs() <= rearmThreshold) {
        _armed = true;
      } else if (_lastTrigger != null &&
          timestamp.difference(_lastTrigger!) >= rearmDelay) {
        _baselineAngle = angle;
        _armed = true;
      }
      return null;
    }

    if (_lastTrigger != null &&
        timestamp.difference(_lastTrigger!) < minTriggerInterval) {
      return null;
    }
    if (delta >= triggerThreshold) {
      _armed = false;
      _lastTrigger = timestamp;
      return TiltDirection.up;
    }
    if (delta <= -triggerThreshold) {
      _armed = false;
      _lastTrigger = timestamp;
      return TiltDirection.down;
    }
    return null;
  }
}
