import 'package:chale_act/core/tactile_button.dart';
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

    await tester.pumpWidget(const ChaleActApp(showIntro: false));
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

  testWidgets('home content fills the landscape canvas, nav stays centered', (
    tester,
  ) async {
    await pumpLandscapeApp(tester);

    // 740 logical wide: the UI must spread over the real landscape screen,
    // not float a portrait-width column down the middle.
    final listView = find.byType(ListView).first;
    expect(tester.getSize(listView).width, 740);
    expect(tester.getCenter(listView).dx, closeTo(370, 1));

    // The bottom nav pill stays a centered, thumb-friendly width.
    final playCenter = tester.getCenter(find.text('Play')).dx;
    final createCenter = tester.getCenter(find.text('Create')).dx;
    expect((playCenter + createCenter) / 2, closeTo(370, 1));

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

  testWidgets('extreme short-landscape viewport survives a full round', (
    tester,
  ) async {
    // 800x280 logical: the shortest real-world landscape band (folding
    // devices, small tablets). Nothing may overflow or throw.
    tester.view.physicalSize = const Size(1600, 560);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ChaleActApp(showIntro: false));
    await tester.pump();

    await startRound(tester);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('GOT IT!'), findsOneWidget);

    final game = Provider.of<GameProvider>(
      tester.element(find.text('GOT IT!')),
      listen: false,
    );
    game.finishRound();
    await tester.pump();
    expect(find.text('Round Recap'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));

    expect(tester.takeException(), isNull);
  });

  testWidgets('side buttons fill their 200px column on the phone screen', (
    tester,
  ) async {
    // OPPO CPH2781 landscape: 2372x1080 physical at 3.0 dpr.
    tester.view.physicalSize = const Size(2372, 1080);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ChaleActApp(showIntro: false));
    await tester.pump();
    await startRound(tester);
    await tester.pump(const Duration(seconds: 3));

    // Regression: the buttons used to shrink-wrap the label text and drift
    // to the screen edge, so the visible tap target was tiny.
    final gotIt = find.ancestor(
      of: find.text('GOT IT!'),
      matching: find.byType(TactileButton),
    );
    expect(tester.getSize(gotIt).width, 200);
    expect(tester.getRect(gotIt).right, lessThanOrEqualTo(2372 / 3 - 19));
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
