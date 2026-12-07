import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

import '../models/party.dart';

/// Forehead-tilt detector tuned for real parties on real phones.
///
/// Absolute Z thresholds fail because players rest the phone on their
/// forehead at every angle from flat-to-face-up to near-vertical, and cheap
/// sensors differ in bias. So on arm the service CALIBRATES: it samples the
/// player's resting pose, takes the median Z as the baseline, and derives an
/// adaptive threshold from the sensor noise. Triggers are then relative to
/// that baseline:
///
///   z - baseline <= -delta  ->  GOT IT (nod down)
///   z - baseline >= +delta  ->  PASS   (tip up)
///
/// Detection is edge-triggered with hysteresis (the phone must return near
/// neutral before the next trigger) and a 900 ms debounce, so holding a tilt
/// never sprays repeats. [recalibrate] re-reads the pose mid-round when the
/// player repositions the phone.
class TiltService {
  TiltService({
    Stream<AccelerometerEvent> Function()? streamFactory,
    DateTime Function()? clock,
  }) : _streamFactory =
           streamFactory ??
           (() => accelerometerEventStream(
             samplingPeriod: SensorInterval.gameInterval,
           )),
       _clock = clock ?? DateTime.now;

  static const Duration debounce = Duration(milliseconds: 900);
  static const int calibrationSamples = 24; // ~480ms at game rate
  static const double minDelta = 3.6;
  static const double maxDelta = 7.0;
  static const double _rearmFactor = 0.55;

  final Stream<AccelerometerEvent> Function() _streamFactory;
  final DateTime Function() _clock;

  StreamSubscription<AccelerometerEvent>? _subscription;
  final List<double> _calibrationBuffer = [];
  double? _baselineZ;
  double _delta = 5.2;
  bool _armedForNextTrigger = false;
  DateTime? _lastTrigger;
  bool _skippedFirstJunk = false;

  /// True once the resting pose has been sampled and triggers are live.
  bool get calibrated => _baselineZ != null;

  bool get isRunning => _subscription != null;

  void start(
    void Function(CardStatus status) onTilt, {
    void Function()? onReady,
    void Function()? onUnavailable,
  }) {
    stop();
    _beginCalibration();
    _subscription = _streamFactory().listen(
      (event) => _onSample(event.z, onTilt, onReady),
      onError: (Object _) {
        stop();
        onUnavailable?.call();
      },
      cancelOnError: true,
    );
  }

  /// Re-samples the current pose as the new neutral (player shifted the
  /// phone on their forehead). Detection pauses until recalibrated.
  void recalibrate() {
    _beginCalibration();
  }

  void _beginCalibration() {
    _calibrationBuffer.clear();
    _baselineZ = null;
    _armedForNextTrigger = false;
    _lastTrigger = null;
    _skippedFirstJunk = false;
  }

  void stop() {
    _subscription?.cancel();
    _subscription = null;
    _beginCalibration();
  }

  void _onSample(
    double z,
    void Function(CardStatus status) onTilt,
    void Function()? onReady,
  ) {
    // Some devices report a stale zero frame before the first real reading.
    if (!_skippedFirstJunk) {
      _skippedFirstJunk = true;
      if (z.abs() < 0.5) return;
    }

    final baseline = _baselineZ;
    if (baseline == null) {
      _calibrationBuffer.add(z);
      if (_calibrationBuffer.length < calibrationSamples) return;
      _finishCalibration();
      onReady?.call();
      return;
    }

    final offset = z - baseline;
    if (offset.abs() <= _delta * _rearmFactor) {
      _armedForNextTrigger = true;
      return;
    }
    if (!_armedForNextTrigger) return;
    if (offset.abs() < _delta) return;
    final now = _clock();
    final last = _lastTrigger;
    if (last != null && now.difference(last) < debounce) return;
    _armedForNextTrigger = false;
    _lastTrigger = now;
    onTilt(offset < 0 ? CardStatus.correct : CardStatus.pass);
  }

  void _finishCalibration() {
    final sorted = List.of(_calibrationBuffer)..sort();
    _baselineZ = sorted[sorted.length ~/ 2];
    final mean =
        _calibrationBuffer.reduce((a, b) => a + b) / _calibrationBuffer.length;
    final variance =
        _calibrationBuffer
            .map((s) => (s - mean) * (s - mean))
            .reduce((a, b) => a + b) /
        _calibrationBuffer.length;
    // Noisier sensors (and fidgety players) need a bigger swing to count.
    _delta = (2.4 + 3.0 * math.sqrt(variance)).clamp(minDelta, maxDelta);
    _armedForNextTrigger = true;
  }

  void dispose() => stop();
}
