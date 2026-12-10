import 'dart:async';

import 'package:chale_act/core/app_colors.dart';
import 'package:chale_act/data/default_decks.dart';
import 'package:chale_act/models/deck.dart';
import 'package:chale_act/models/party.dart';
import 'package:chale_act/models/accelerometer_sample.dart';
import 'package:chale_act/services/haptics_service.dart';
import 'package:chale_act/services/empty_motion_service.dart';
import 'package:chale_act/services/motion_service.dart';
import 'package:chale_act/services/sound_service.dart';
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
      motionService: const EmptyMotionService(),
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

      await Future<void>.delayed(const Duration(milliseconds: 3200));
      expect(game.phase, GamePhase.playing);
      expect(game.timeLeft, inInclusiveRange(27, 30));
      expect(game.gameQueue.toSet(), deck.prompts.toSet());
    });

    test(
      'correct scores and pass does not; queue advances immediately',
      () async {
        game.openSetup(deck);
        game.startCountdown();
        await Future<void>.delayed(const Duration(milliseconds: 3200));

        game.handleCardAction(CardStatus.correct);
        expect(game.roundScore, 1);
        expect(game.currentPromptIndex, 1);

        game.handleCardAction(CardStatus.pass);
        expect(game.roundScore, 1);
        expect(game.roundResults.length, 2);
        expect(game.currentPromptIndex, 2);
      },
    );

    test(
      'finishing during a countdown is not resurrected by the loop',
      () async {
        game.openSetup(deck);
        game.startCountdown();
        await Future<void>.delayed(const Duration(milliseconds: 100));
        game.finishRound();
        expect(game.phase, GamePhase.results);
        // Let every in-flight countdown step elapse; none may restart the round.
        await Future<void>.delayed(const Duration(milliseconds: 3600));
        expect(game.phase, GamePhase.results);
      },
    );

    test('rapid taps register every card with no lock or delay', () async {
      game.openSetup(deck);
      game.startCountdown();
      await Future<void>.delayed(const Duration(milliseconds: 3200));

      game.handleCardAction(CardStatus.correct);
      game.handleCardAction(CardStatus.correct);
      game.handleCardAction(CardStatus.pass);
      expect(game.roundResults.length, 3);
      expect(game.roundScore, 2);
    });

    test('team mode awards points and disputes keep totals in sync', () async {
      party.teamMode = true;
      game.openSetup(deck);
      game.startCountdown();
      await Future<void>.delayed(const Duration(milliseconds: 3200));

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

      game.returnToDecks();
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
      await Future<void>.delayed(const Duration(milliseconds: 3200));
      game.abortGame();
      expect(game.phase, GamePhase.none);
    });

    test('forehead tilt scores only while the round is live', () async {
      // Broadcast: samples emitted while nothing is subscribed are dropped,
      // exactly like a real accelerometer stream.
      final controller = StreamController<AccelerometerSample>.broadcast();
      final provider = GameProvider(
        party,
        SoundService()..enabled = false,
        motionService: _StreamMotionService(controller.stream),
      );
      final base = DateTime(2026, 1, 1);
      void tilt(double y, double z, int milliseconds) {
        controller.add(
          AccelerometerSample(
            x: 0,
            y: y,
            z: z,
            timestamp: base.add(Duration(milliseconds: milliseconds)),
          ),
        );
      }

      provider.openSetup(deck);
      provider.selectMode(PlayMode.forehead);
      provider.startCountdown();

      // No tilt sampling while the countdown is still running.
      tilt(-8, 5, 0);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(provider.roundResults, isEmpty);
      expect(provider.tiltCalibrated, isFalse);

      await Future<void>.delayed(const Duration(milliseconds: 3200));
      expect(provider.phase, GamePhase.playing);

      // The hold pose averages an 8-sample window before locking.
      for (var i = 0; i < 8; i++) {
        tilt(0, 9.8, 4000 + i * 20);
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(provider.tiltCalibrated, isTrue);

      // ~37° tip up from the baseline = Got It.
      tilt(6.2, 7.2, 4200);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(provider.roundResults.last.status, CardStatus.correct);

      // Return to neutral (re-arm), then nod down = Pass.
      tilt(0, 9.8, 4600);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      tilt(-5.6, 7.5, 5200);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(provider.roundResults.last.status, CardStatus.pass);

      provider.abortGame();
      expect(provider.tiltCalibrated, isFalse);
      await controller.close();
    });

    test('abort mid-round cannot resurrect the round and next round starts clean', () async {
      game.openSetup(deck);
      game.startCountdown();
      await Future<void>.delayed(const Duration(milliseconds: 3200));

      game.handleCardAction(CardStatus.correct);
      game.abortGame();

      // Nothing was scheduled by the action, so nothing can leak into the
      // next round; starting again must begin from a pristine machine.
      game.openSetup(deck);
      game.startCountdown();
      await Future<void>.delayed(const Duration(milliseconds: 3200));
      expect(game.phase, GamePhase.playing);
      expect(game.currentPromptIndex, 0);
      expect(game.roundResults, isEmpty);
    });

    test('finishRound is idempotent', () async {
      party.teamMode = true;
      game.openSetup(deck);
      game.startCountdown();
      await Future<void>.delayed(const Duration(milliseconds: 3200));

      game.handleCardAction(CardStatus.correct);
      game.finishRound();
      final firstScore = party.teams[0].score;
      expect(firstScore, 1); // awarded once, at results
      game.finishRound(); // timer + back button race
      expect(party.teams[0].score, firstScore);

      game.toggleResultItem(99); // stale ListView index
      expect(game.roundResults.length, 1);
    });

    test('abort and finish ignore calls from stale transition snapshots', () async {
      // PopScope can hand abortGame a one-frame-stale phase; calling it (or
      // finishRound) outside a live countdown/round must be a no-op.
      game.abortGame();
      expect(game.phase, GamePhase.none);
      game.finishRound();
      expect(game.phase, GamePhase.none);
    });

    test('rapid got-it/pass taps register instantly with sound ON', () async {
      // Crash regression: taps used to lazily build native audio players on
      // the input path; a failing device audio stack retried per tap,
      // starved the platform thread and ANR-killed the app mid-round.
      final liveGame = GameProvider(
        party,
        SoundService(),
        motionService: const EmptyMotionService(),
      );
      liveGame.openSetup(deck);
      liveGame.startCountdown();
      await Future<void>.delayed(const Duration(milliseconds: 3200));
      expect(liveGame.phase, GamePhase.playing);

      for (var i = 0; i < 6; i++) {
        liveGame.handleCardAction(
          i.isEven ? CardStatus.correct : CardStatus.pass,
        );
        expect(liveGame.roundResults.length, i + 1);
      }
      expect(liveGame.roundScore, 3);
      liveGame.dispose();
    });
  });

  group('SoundService', () {
    test('play and preload are silent no-ops off-device and never throw', () async {
      final sound = SoundService();
      await sound.preload();
      for (final cue in GameSound.values) {
        sound.play(cue);
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(sound.enabled, isTrue);
      sound.releasePlayer();
      sound.dispose();
    });

    test('preload is idempotent and concurrent-safe', () async {
      final sound = SoundService();
      await Future.wait([sound.preload(), sound.preload(), sound.preload()]);
      sound.play(GameSound.tap);
      sound.dispose();
    });
  });
}

class _StreamMotionService implements MotionService {
  _StreamMotionService(this.samples);

  @override
  final Stream<AccelerometerSample> samples;
}
