import 'dart:async';

import 'package:chale_act/data/default_decks.dart';
import 'package:chale_act/models/accelerometer_sample.dart';
import 'package:chale_act/models/party.dart';
import 'package:chale_act/services/haptics_service.dart';
import 'package:chale_act/services/motion_service.dart';
import 'package:chale_act/services/sound_service.dart';
import 'package:chale_act/state/game_provider.dart';
import 'package:chale_act/state/party_provider.dart';
import 'package:chale_act/views/game/game_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _StreamMotionService implements MotionService {
  _StreamMotionService(this.samples);
  @override
  final Stream<AccelerometerSample> samples;
}

void main() {
  testWidgets('portrait round with live tilt calibration does not loop layout',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.8125;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
    final base = DateTime(2026, 1, 1);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<PartyProvider>.value(value: party),
          ChangeNotifierProvider<GameProvider>.value(value: game),
        ],
        child: const MaterialApp(
          home: Stack(children: [GameScreen()]),
        ),
      ),
    );

    game.openSetup(defaultDecks.first);
    game.selectMode(PlayMode.forehead);
    game.startCountdown();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 3));
    expect(game.phase, GamePhase.playing);
    expect(tester.takeException(), isNull, reason: 'round start');

    void sample(double y, double z, int ms) {
      controller.add(
        AccelerometerSample(
          x: 0,
          y: y,
          z: z,
          timestamp: base.add(Duration(milliseconds: ms)),
        ),
      );
    }

    // Hold pose averages over the calibration window, then a noisy 50 Hz
    // stream like a real resting phone.
    for (var i = 0; i < 8; i++) {
      sample(0.05 * (i.isEven ? 1 : -1), 9.8, 4000 + i * 20);
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(game.tiltCalibrated, isTrue);

    for (var i = 0; i < 60; i++) {
      sample(0.05 * (i.isEven ? 1 : -1), 9.8, 4200 + i * 20);
      await tester.pump(const Duration(milliseconds: 20));
    }

    expect(tester.takeException(), isNull, reason: 'after tilt samples');
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull, reason: 'idle frames');
    expect(find.text('GOT IT!'), findsOneWidget);
    game.dispose();
    await controller.close();
  });
}
