import 'dart:math' as math;

import '../core/tilt_angle.dart';
import 'tilt_gesture_detector.dart';

class _PendingSample {
  const _PendingSample(this.x, this.y, this.z, this.timestamp);

  final double x;
  final double y;
  final double z;
  final DateTime timestamp;
}

/// Turns raw accelerometer samples into [TiltDirection] gestures the way the
/// forehead mode actually plays: the phone may be on the forehead in portrait
/// or either landscape edge, and the sensor frame never rotates with the UI.
///
/// So instead of assuming `atan2(y, z)` is "up/down" (true in portrait, noise
/// in landscape where gravity sits on device x), the tracker captures the
/// in-plane direction of world "up" from gravity while the hold pose locks,
/// then measures every pitch angle against that captured frame. The same nod
/// then scores identically no matter which way the party is holding the phone.
class HeadTiltTracker {
  HeadTiltTracker({
    TiltGestureDetector? detector,
    this.frameSamples = 4,
    this.minInPlaneRatio = 0.35,
    this.offFrameRatio = 0.25,
    this.offFrameSamples = 40,
  }) : _detector = detector ?? TiltGestureDetector();

  final TiltGestureDetector _detector;

  /// Gravity samples averaged (circular mean) to capture the hold-pose "up"
  /// direction before any angle is fed to the gesture detector.
  final int frameSamples;

  /// Below this share of gravity inside the screen plane the phone is lying
  /// near-flat; its horizontal direction is noise, so the tracker falls back
  /// to the legacy portrait axis instead of chasing it.
  final double minInPlaneRatio;

  /// After this share of gravity leaves the screen plane (phone turned away
  /// from the forehead or rotated mid-round) the captured frame no longer
  /// describes the head, and the tracker re-locks after [offFrameSamples]
  /// consecutive samples.
  final double offFrameRatio;
  final int offFrameSamples;

  final List<_PendingSample> _pending = [];
  double _sumSin = 0;
  double _sumCos = 0;
  double _inPlaneSum = 0;
  double _normSum = 0;
  double? _holdUpAngle;
  bool _frameConfident = false;
  int _offFrameStreak = 0;

  bool get isCalibrated => _holdUpAngle != null && _detector.isCalibrated;

  void reset() {
    _pending.clear();
    _sumSin = 0;
    _sumCos = 0;
    _inPlaneSum = 0;
    _normSum = 0;
    _holdUpAngle = null;
    _frameConfident = false;
    _offFrameStreak = 0;
    _detector.reset();
  }

  TiltDirection? processSample(
    double x,
    double y,
    double z,
    DateTime timestamp,
  ) {
    final norm = math.sqrt(x * x + y * y + z * z);
    // Free fall or a bus spike: not a gravity pose yet.
    if (norm < 1.0) return null;

    final inPlane = math.sqrt(x * x + y * y);

    if (_holdUpAngle == null) {
      _pending.add(_PendingSample(x, y, z, timestamp));
      _sumSin += y / norm;
      _sumCos += x / norm;
      _inPlaneSum += inPlane;
      _normSum += norm;
      if (_pending.length >= frameSamples) {
        final confident =
            _normSum > 0 && _inPlaneSum / _normSum >= minInPlaneRatio;
        // [frameSamples] stays below the detector's baseline window, so the
        // buffered samples only ever feed calibration, never a trigger.
        _holdUpAngle = confident
            ? circularMeanAngle(_sumSin, _sumCos)
            : math.pi / 2;
        _frameConfident = confident;
        final buffered = List<_PendingSample>.of(_pending);
        _pending.clear();
        for (final s in buffered) {
          _detector.processSample(
            pitchAboutHoldPose(
              x: s.x,
              y: s.y,
              z: s.z,
              holdUpAngle: _holdUpAngle!,
            ),
            s.timestamp,
          );
        }
      }
      return null;
    }

    if (_frameConfident) {
      if (inPlane < offFrameRatio * norm) {
        if (++_offFrameStreak >= offFrameSamples) {
          // The phone left the forehead (or was rotated in-plane and the
          // pose changed); re-lock the frame from wherever it settled.
          reset();
          return null;
        }
      } else {
        _offFrameStreak = 0;
      }
    }

    return _detector.processSample(
      pitchAboutHoldPose(
        x: x,
        y: y,
        z: z,
        holdUpAngle: _holdUpAngle!,
      ),
      timestamp,
    );
  }
}
