import 'package:chale_act/main.dart';
import 'package:chale_act/models/party.dart';
import 'package:chale_act/state/game_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('orientation is never forced — rotation follows the party', (
    tester,
  ) async {
    final orientationCalls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'SystemChrome.setPreferredOrientations') {
            orientationCalls.add(call);
          }
          return null;
        });

    await tester.pumpWidget(const ChaleActApp(showIntro: false));
    await tester.pump();

    final game = Provider.of<GameProvider>(
      tester.element(find.text('Accra Rush Hour Mix')),
      listen: false,
    );

    // Browsing the decks: no orientation request.
    expect(orientationCalls, isEmpty);

    game.openSetup(game.party.decks.first);
    game.selectMode(PlayMode.forehead);
    game.startCountdown();
    await tester.pump();

    // Countdown: still no request. Programmatic orientation flips churned
    // the engine mid-round and ANR-killed the app on real phones, so the
    // app adapts to whatever orientation the party chooses instead.
    expect(orientationCalls, isEmpty);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(game.phase, GamePhase.playing);

    game.finishRound();
    await tester.pump();
    expect(game.phase, GamePhase.results);

    game.returnToDecks();
    await tester.pump();

    // The whole session never touched the platform orientation API.
    expect(orientationCalls, isEmpty);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });
}
