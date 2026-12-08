import 'package:chale_act/main.dart';
import 'package:chale_act/state/game_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    // Samsung-like: 1080x2340 @2.8125dpr → 384x832 logical.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.8125;
    // Display cutout top 94px → 33.4dp; nav bar bottom 45px → 16dp.
    tester.view.viewPadding = const FakeViewPadding(top: 33, bottom: 16);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewPadding);

    await tester.pumpWidget(const ChaleActApp(showIntro: false));
    await tester.pump();
  }

  void setLandscape(WidgetTester tester) {
    // Rotate to landscape: 2340x1080 → 832x384 logical.
    // In landscape the cutout is on the LEFT (94px → 33dp).
    tester.view.physicalSize = const Size(2340, 1080);
    tester.view.viewPadding = const FakeViewPadding(left: 33, bottom: 16);
  }

  void setPortrait(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.viewPadding = const FakeViewPadding(top: 33, bottom: 16);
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
    await tester.pump(const Duration(seconds: 3));
  }

  testWidgets('rotation to landscape on home does not crash', (tester) async {
    await pumpApp(tester);
    expect(find.text('Accra Rush Hour Mix'), findsOneWidget);

    setLandscape(tester);
    await tester.pump();
    expect(find.text('Accra Rush Hour Mix'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rotation on Teams tab does not crash', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Teams'), warnIfMissed: false);
    await tester.pump();

    setLandscape(tester);
    await tester.pump();
    expect(find.text('Party Teams'), findsOneWidget);
    expect(tester.takeException(), isNull);

    setPortrait(tester);
    await tester.pump();
    expect(find.text('Party Teams'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rotation mid-round does not crash', (tester) async {
    await pumpApp(tester);
    expect(tester.takeException(), isNull, reason: 'after boot');
    await startRound(tester);
    expect(tester.takeException(), isNull, reason: 'after startRound');

    // Rotate to landscape while playing.
    setLandscape(tester);
    await tester.pump();
    expect(tester.takeException(), isNull, reason: 'after rotate pump1');
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull, reason: 'after rotate pump2');
    expect(find.text('GOT IT!'), findsOneWidget);

    // Rotate back to portrait mid-round.
    setPortrait(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('GOT IT!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rotation on results screen does not crash', (tester) async {
    await pumpApp(tester);
    await startRound(tester);

    final game = Provider.of<GameProvider>(
      tester.element(find.text('GOT IT!')),
      listen: false,
    );
    game.finishRound();
    await tester.pump();
    expect(find.text('Round Recap'), findsOneWidget);

    setLandscape(tester);
    await tester.pump();
    expect(find.text('Round Recap'), findsOneWidget);
    expect(tester.takeException(), isNull);

    setPortrait(tester);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('rotation on Create tab with keyboard open does not crash', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Create'), warnIfMissed: false);
    await tester.pump();
    expect(find.text('Create Deck'), findsOneWidget);

    setLandscape(tester);
    await tester.pump();
    expect(find.text('Create Deck'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rotation on setup sheet does not crash', (tester) async {
    await pumpApp(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -140));
    await tester.pump();
    await tester.tap(find.text('Play Now'));
    await tester.pump(const Duration(milliseconds: 500));

    setLandscape(tester);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('START ROUND'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
