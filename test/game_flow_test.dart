import 'package:chale_act/core/app_colors.dart';
import 'package:chale_act/data/default_decks.dart';
import 'package:chale_act/models/deck.dart';
import 'package:chale_act/models/party.dart';
import 'package:chale_act/services/haptics_service.dart';
import 'package:chale_act/services/sound_service.dart';
import 'package:chale_act/services/tilt_service.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:chale_act/state/game_provider.dart';
import 'package:chale_act/state/party_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PartyProvider party;
  late GameProvider game;

  setUp(() {
    party = PartyProvider(SoundService()..enabled = false, HapticsService());
    game = GameProvider(
      party,
      SoundService()..enabled = false,
      tiltService: TiltService(
        streamFactory: () => const Stream<AccelerometerEvent>.empty(),
      ),
    );
  });

  group('PartyProvider', () {
    test('starts with the six default decks', () {
      expect(party.decks.length, defaultDecks.length);
      expect(party.decks.first.title, 'Trotro & Traffic');
    });

    test('custom deck needs a name and at least 3 prompts', () {
      party.customPrompts.addAll(['a', 'b']);
      expect(party.saveCustomDeck(rawTitle: 'Squad'), isNull);
      expect(party.decks.length, defaultDecks.length);

      party.customPrompts.add('c');
      final id = party.saveCustomDeck(rawTitle: '   ');
      expect(id, isNull);

      final savedId = party.saveCustomDeck(rawTitle: 'Squad');
      expect(savedId, isNotNull);
      expect(party.decks.first.title, 'Squad');
      expect(party.decks.first.category, 'Custom');
      expect(party.customPrompts, isEmpty);
    });

    test('duplicate quick-add idea is rejected', () {
      expect(party.quickAddPrompt('Eating hot Banku with Okro'), isTrue);
      expect(party.quickAddPrompt('Eating hot Banku with Okro'), isFalse);
      expect(party.customPrompts.length, 1);
    });

    test('blank team name falls back to default', () {
      party.updateTeamName(0, '   ');
      expect(party.teams[0].name, 'Team Jollof');
      party.updateTeamName(1, 'Team Kelewele');
      expect(party.teams[1].name, 'Team Kelewele');
    });

    test('team score never drops below zero', () {
      party.adjustTeamScore(0, -1);
      expect(party.teams[0].score, 0);
    });

    test('quick mix combines every deck prompt', () {
      final deck = party.quickMixDeck();
      final total = party.decks.fold<int>(
        0,
        (sum, d) => sum + d.prompts.length,
      );
      expect(deck.prompts.length, total);
    });
  });

  group('GameProvider', () {
    final deck = Deck(
      id: 'test',
      title: 'Test Deck',
      emoji: '🧪',
      category: 'Custom',
      difficulty: 'Easy',
      description: 'test',
      gradientTop: AppColors.surface,
      gradientBottom: AppColors.surface,
      borderColor: AppColors.surface,
      badgeBackground: AppColors.surface,
      badgeForeground: AppColors.surface,
      prompts: const ['one', 'two', 'three', 'four'],
    );

    test('countdown runs then round starts with a shuffled queue', () async {
      game.openSetup(deck);
      game.selectTimer(30);
      expect(game.phase, GamePhase.setup);

      game.startCountdown();
      expect(game.phase, GamePhase.countdown);
      expect(game.countdownHint, contains('Forehead'));

      await Future<void>.delayed(const Duration(seconds: 3));
      expect(game.phase, GamePhase.playing);
      expect(game.timeLeft, inInclusiveRange(27, 30));
      expect(game.gameQueue.toSet(), deck.prompts.toSet());
    });

    test(
      'correct scores and pass does not; queue advances after lock',
      () async {
        game.openSetup(deck);
        game.startCountdown();
        await Future<void>.delayed(const Duration(seconds: 3));

        game.handleCardAction(CardStatus.correct);
        expect(game.isActionLocked, isTrue);
        expect(game.roundScore, 1);

        await Future<void>.delayed(const Duration(milliseconds: 300));
        expect(game.isActionLocked, isFalse);
        expect(game.currentPromptIndex, 1);

        game.handleCardAction(CardStatus.pass);
        await Future<void>.delayed(const Duration(milliseconds: 300));
        expect(game.roundScore, 1);
        expect(game.roundResults.length, 2);
      },
    );

    test('double actions during the 240ms lock are ignored', () async {
      game.openSetup(deck);
      game.startCountdown();
      await Future<void>.delayed(const Duration(seconds: 3));

      game.handleCardAction(CardStatus.correct);
      game.handleCardAction(CardStatus.correct);
      expect(game.roundResults.length, 1);
    });

    test('team mode awards points and disputes keep totals in sync', () async {
      party.teamMode = true;
      game.openSetup(deck);
      game.startCountdown();
      await Future<void>.delayed(const Duration(seconds: 3));

      game.handleCardAction(CardStatus.correct);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(game.roundScore, 1);
      expect(party.teams[0].score, 0);

      game.finishRound();
      expect(game.phase, GamePhase.results);
      expect(party.teams[0].score, 1);
      expect(game.roundTeamAwarded, isTrue);

      game.toggleResultItem(0); // dispute: correct -> pass
      expect(party.teams[0].score, 0);

      game.toggleResultItem(0); // restore
      expect(party.teams[0].score, 1);

      game.abortGame();
      expect(game.phase, GamePhase.none);
    });

    test('play again rotates team in team mode', () {
      party.teamMode = true;
      expect(party.activeTeamIndex, 0);
      game.playAgain();
      expect(party.activeTeamIndex, 1);
    });

    test('abort stops the round', () async {
      game.openSetup(deck);
      game.startCountdown();
      await Future<void>.delayed(const Duration(seconds: 3));
      game.abortGame();
      expect(game.phase, GamePhase.none);
    });
  });
}
