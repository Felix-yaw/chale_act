import 'dart:async';
import 'dart:math' as math;

import 'package:chale_act/data/default_decks.dart';
import 'package:chale_act/models/accelerometer_sample.dart';
import 'package:chale_act/models/party.dart';
import 'package:chale_act/services/haptics_service.dart';
import 'package:chale_act/services/motion_service.dart';
import 'package:chale_act/services/sound_service.dart';
import 'package:chale_act/state/game_provider.dart';
import 'package:chale_act/state/party_provider.dart';
import 'package:flutter_test/flutter_test.dart';

class _StreamMotionService implements MotionService {
  _StreamMotionService(this.samples);
  @override
  final Stream<AccelerometerSample> samples;
}

/// Raw gravity for a phone held [roll] inside the face plane and pitched by
/// [pitch]. Mirrors the forehead hold: gravity mostly in-plane, screen facing
/// out. Positive pitch = tip head up.
({double x, double y, double z}) gravity({
  required double roll,
  double pitch = 0,
}) {
  final ay = 9.8 * math.cos(pitch);
  final az = 9.8 * math.sin(pitch) + 0.6;
  final c = math.cos(roll);
  final s = math.sin(roll);
  return (x: -ay * s, y: ay * c, z: az);
}

void main() {
  final base = DateTime(2026, 1, 1);

  /// Runs a forehead round, calibrates the tilt hold at [roll], then performs
  /// one physical nod and returns the CardStatus it scored (null if none).
  Future<CardStatus?> scoreNod(
    WidgetTester tester, {
    required double roll,
    required double pitch,
  }) async {
    final controller = StreamController<AccelerometerSample>.broadcast();
    final party = PartyProvider(
      SoundService()..enabled = false,
      HapticsService(),
    );
    final game = GameProvider(
      party,
      SoundService()..enabled = false,
      motionService: _StreamMotionService(controller.stream),
    );
    game.openSetup(defaultDecks.first);
    game.selectMode(PlayMode.forehead);
    game.startCountdown();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 3));
    expect(game.phase, GamePhase.playing);

    void emit(({double x, double y, double z}) g, int ms) {
      controller.add(
        AccelerometerSample(
          x: g.x,
          y: g.y,
          z: g.z,
          timestamp: base.add(Duration(milliseconds: ms)),
        ),
      );
    }

    // Hold pose to lock the frame + baseline.
    for (var i = 0; i < 12; i++) {
      emit(gravity(roll: roll), 4000 + i * 20);
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(game.tiltCalibrated, isTrue, reason: 'hold pose calibrated');

    // One clear nod, paced past the detector's cooldown window.
    for (var i = 0; i < 6; i++) {
      emit(gravity(roll: roll), 5000 + i * 20);
      await tester.pump(const Duration(milliseconds: 20));
    }
    final before = game.roundResults.length;
    for (var i = 0; i < 4; i++) {
      emit(gravity(roll: roll, pitch: pitch), 5500 + i * 20);
      await tester.pump(const Duration(milliseconds: 20));
    }

    final scored = game.roundResults.length > before
        ? game.roundResults.last.status
        : null;
    game.dispose();
    await controller.close();
    return scored;
  }

  testWidgets('forehead tilt scores a card when held landscape', (
    tester,
  ) async {
    // Regression: landscape previously produced no gesture at all because the
    // pitch was read on a fixed device axis.
    final landscape = await scoreNod(
      tester,
      roll: math.pi / 2,
      pitch: 0.6,
    );
    expect(landscape, isNotNull, reason: 'landscape nod must score a card');
  });

  testWidgets('the same nod scores the same in portrait and landscape', (
    tester,
  ) async {
    final portrait = await scoreNod(tester, roll: 0, pitch: 0.6);
    final landscapeLeft = await scoreNod(tester, roll: math.pi / 2, pitch: 0.6);
    final landscapeRight = await scoreNod(
      tester,
      roll: -math.pi / 2,
      pitch: 0.6,
    );
    expect(portrait, isNotNull);
    expect(landscapeLeft, portrait);
    expect(landscapeRight, portrait);
  });
}
