import 'dart:async';

import 'package:chale_act/models/party.dart';
import 'package:chale_act/services/tilt_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StreamController<AccelerometerEvent> controller;
  late TiltService tilt;
  late List<CardStatus> triggers;
  late bool unavailable;
  late int readyCount;
  late DateTime fakeNow;

  setUp(() {
    controller = StreamController<AccelerometerEvent>();
    fakeNow = DateTime(2026);
    tilt = TiltService(
      streamFactory: () => controller.stream,
      clock: () => fakeNow,
    );
    triggers = [];
    unavailable = false;
    readyCount = 0;
    tilt.start(
      triggers.add,
      onReady: () => readyCount++,
      onUnavailable: () => unavailable = true,
    );
  });

  tearDown(() async {
    tilt.dispose();
    await controller.close();
  });

  void sample(double z) {
    controller.add(AccelerometerEvent(0, 0, z, fakeNow));
  }

  void samples(int count, double z) {
    for (var i = 0; i < count; i++) {
      sample(z);
    }
  }

  Future<void> flush() =>
      Future<void>.delayed(const Duration(milliseconds: 20));

  void advanceClock(int ms) =>
      fakeNow = fakeNow.add(Duration(milliseconds: ms));

  Future<void> calibrateAt(double z) async {
    samples(TiltService.calibrationSamples, z);
    await flush();
  }

  test('calibrates from resting pose before arming triggers', () async {
    // Tilting DURING calibration must not score.
    sample(9.8);
    sample(-8);
    sample(9.8);
    await flush();
    expect(triggers, isEmpty);
    expect(tilt.calibrated, isFalse);

    samples(TiltService.calibrationSamples, 9.8);
    await flush();
    expect(tilt.calibrated, isTrue);
    expect(readyCount, 1);
  });

  test('nod down from a face-up baseline triggers Got It', () async {
    await calibrateAt(9.8);
    sample(2.0); // deep nod: offset -7.8
    await flush();
    expect(triggers, [CardStatus.correct]);
  });

  test('works from a near-vertical forehead pose (baseline ~0)', () async {
    await calibrateAt(0.5);
    sample(-5.5); // nod down: offset -6.0
    await flush();
    expect(triggers, [CardStatus.correct]);

    // Return near baseline re-arms, then tip up = pass.
    samples(4, 0.5);
    advanceClock(1000);
    sample(6.5);
    await flush();
    expect(triggers, [CardStatus.correct, CardStatus.pass]);
  });

  test('holding a tilt only fires once until re-armed', () async {
    await calibrateAt(9.8);
    for (var i = 0; i < 30; i++) {
      sample(2.0);
      advanceClock(20);
    }
    await flush();
    expect(triggers, [CardStatus.correct]);
  });

  test('debounce blocks a second tilt inside 900ms', () async {
    await calibrateAt(9.8);
    sample(2.0);
    await flush();
    expect(triggers.length, 1);

    samples(4, 9.8); // re-arm quickly
    advanceClock(300); // still inside debounce window
    sample(2.0);
    await flush();
    expect(triggers.length, 1);

    advanceClock(700); // now past 900ms
    sample(2.0);
    await flush();
    expect(triggers.length, 2);
  });

  test('noisier resting pose demands a bigger tilt', () async {
    for (var i = 0; i < TiltService.calibrationSamples; i++) {
      sample(9.8 + (i.isEven ? 1.8 : -1.8)); // ±1.8 jitter
    }
    await flush();
    expect(tilt.calibrated, isTrue);

    sample(9.8 - 2.5); // small wiggle, below adaptive threshold
    advanceClock(1000);
    await flush();
    expect(triggers, isEmpty);

    sample(0.5); // decisive nod
    await flush();
    expect(triggers, [CardStatus.correct]);
  });

  test('recalibrate pauses triggers until pose is re-read', () async {
    await calibrateAt(9.8);
    sample(2.0);
    await flush();
    expect(triggers.length, 1);

    tilt.recalibrate();
    expect(tilt.calibrated, isFalse);
    advanceClock(1000);
    sample(2.0); // no triggers while re-calibrating
    await flush();
    expect(triggers.length, 1);

    // New resting pose is near-vertical now.
    await calibrateAt(0.5);
    advanceClock(1000);
    sample(-6.0);
    await flush();
    expect(triggers.length, 2);
  });

  test('stream errors mark tilt unavailable and stop detection', () async {
    await calibrateAt(9.8);
    controller.addError('no sensor');
    await flush();
    expect(unavailable, isTrue);
    expect(tilt.isRunning, isFalse);
    expect(tilt.calibrated, isFalse);
  });

  test('leading zero frame from a cold sensor is ignored', () async {
    sample(0); // stale zero frame
    await calibrateAt(9.8);
    expect(tilt.calibrated, isTrue);
    expect(readyCount, 1);
  });
}
