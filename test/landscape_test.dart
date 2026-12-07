import 'package:chale_act/main.dart';
import 'package:chale_act/state/game_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  Future<void> pumpLandscapeApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1480, 720);
    tester.view.devicePixelRatio = 2.0; // 740x360 logical
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ChaleActApp());
    await tester.pump();
  }

  Future<void> scrollHeroIntoView(WidgetTester tester) async {
    await tester.drag(find.byType(ListView).first, const Offset(0, -140));
    await tester.pump();
  }

  Future<void> startRound(WidgetTester tester) async {
    final game = Provider.of<GameProvider>(
      tester.element(find.text('Accra Rush Hour Mix')),
      listen: false,
    );
    game.openSetup(game.party.decks.first);
    game.selectTimer(30);
    game.startCountdown();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('all tabs render cleanly in landscape', (tester) async {
    await pumpLandscapeApp(tester);
    expect(find.text('Accra Rush Hour Mix'), findsOneWidget);
    await scrollHeroIntoView(tester);
    expect(find.text('Choose Your Vibe'), findsOneWidget);

    await tester.tap(find.text('Teams'), warnIfMissed: false);
    await tester.pump();
    expect(find.text('Party Teams'), findsOneWidget);

    await tester.tap(find.text('Create'), warnIfMissed: false);
    await tester.pump();
    expect(find.text('Create Deck'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('setup sheet builds in landscape', (tester) async {
    await pumpLandscapeApp(tester);
    await scrollHeroIntoView(tester);
    await tester.tap(find.text('Play Now'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('START ROUND'), findsOneWidget);
    expect(find.text('Forehead Tilt'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('full round flow works in landscape', (tester) async {
    await pumpLandscapeApp(tester);

    await startRound(tester);
    expect(find.text('3'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));

    // Gameplay: score one card
    expect(find.text('GOT IT!'), findsOneWidget);
    await tester.tap(find.text('GOT IT!'));
    await tester.pump(const Duration(milliseconds: 300));

    // End the round via the provider (as the timer would)
    final game = Provider.of<GameProvider>(
      tester.element(find.text('GOT IT!')),
      listen: false,
    );
    game.finishRound();
    await tester.pump();
    expect(find.text('Round Recap'), findsOneWidget);

    // Let confetti and count-up animations drain.
    await tester.pump(const Duration(seconds: 3));

    expect(tester.takeException(), isNull);
  });

  testWidgets('back button never exits mid-round', (tester) async {
    await pumpLandscapeApp(tester);

    await startRound(tester);
    await tester.pump(const Duration(seconds: 3));

    // Hardware back during gameplay exits to the decks instead of quitting.
    final didPop = await tester.binding.handlePopRoute();
    await tester.pump();
    expect(didPop, isTrue);
    expect(find.text('Accra Rush Hour Mix'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
