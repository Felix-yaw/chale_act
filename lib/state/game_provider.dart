import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../core/app_colors.dart';
import '../models/deck.dart';
import '../models/party.dart';
import '../services/sound_service.dart';
import '../services/tilt_service.dart';
import 'party_provider.dart';

enum GamePhase { none, setup, countdown, playing, results }

class GameProvider extends ChangeNotifier {
  GameProvider(this.party, this.sound, {TiltService? tiltService})
    : tilt = tiltService ?? TiltService();

  final PartyProvider party;
  final SoundService sound;
  final TiltService tilt;
  final Random _random = Random();

  GamePhase phase = GamePhase.none;

  Deck? selectedDeck;
  int roundDuration = 60;
  PlayMode playMode = PlayMode.forehead;

  // Countdown state
  int countdownStep = 0; // 0-based index into steps

  static const List<({String num, String hype, Color bg})> countdownSteps = [
    (num: '3', hype: 'Get Ready!', bg: AppColors.electricIndigo),
    (num: '2', hype: 'Hold am up!', bg: AppColors.kenteGold),
    (num: '1', hype: 'Chale, Action!', bg: AppColors.adinkraEmerald),
  ];

  // Active round state
  List<String> gameQueue = [];
  int currentPromptIndex = 0;
  int timeLeft = 60;
  final List<RoundResult> roundResults = [];
  bool isActionLocked = false;
  bool roundTeamAwarded = false;

  // Transient feedback signals for the view layer.
  int actionTick = 0;
  CardStatus? lastAction;

  // Forehead-tilt status for the HUD indicator.
  bool tiltCalibrated = false;
  bool _tiltWasCalibrated = false;

  Timer? _timer;
  int _countdownVersion = 0;
  bool _disposed = false;

  String get countdownHint => playMode == PlayMode.forehead
      ? '📱 Place Phone on Forehead!'
      : '🎭 Get Ready to Act It Out!';

  bool get isTeamMode => party.teamMode;

  /// The phone lives on a forehead mid-round; the screen must not sleep.
  void _keepScreenAwake(bool awake) {
    // Platforms without wakelock support simply let the screen sleep.
    WakelockPlus.toggle(enable: awake).catchError((_) {});
  }

  void openSetup(Deck deck) {
    sound.play(GameSound.tap);
    party.haptics.medium();
    selectedDeck = deck;
    phase = GamePhase.setup;
    notifyListeners();
  }

  void closeSetup() {
    phase = GamePhase.none;
    notifyListeners();
  }

  void selectTimer(int seconds) {
    sound.play(GameSound.tap);
    roundDuration = seconds;
    notifyListeners();
  }

  void selectMode(PlayMode mode) {
    sound.play(GameSound.tap);
    playMode = mode;
    notifyListeners();
  }

  void switchActiveTeamFromSheet() {
    sound.play(GameSound.tap);
    party.rotateActiveTeam();
  }

  Future<void> startCountdown() async {
    closeSetup();
    phase = GamePhase.countdown;
    _countdownVersion++;
    final version = _countdownVersion;
    notifyListeners();

    for (var i = 0; i < countdownSteps.length; i++) {
      countdownStep = i;
      sound.play(GameSound.countdown);
      party.haptics.light();
      notifyListeners();
      await Future.delayed(const Duration(milliseconds: 850));
      if (_disposed || version != _countdownVersion) return;
    }
    if (_disposed || version != _countdownVersion) return;
    sound.play(GameSound.go);
    party.haptics.heavy();
    _startGameRound();
  }

  void _startGameRound() {
    final deck = selectedDeck;
    if (deck == null) {
      phase = GamePhase.none;
      notifyListeners();
      return;
    }
    if (deck.prompts.isEmpty) {
      party.toast.show('That deck has no prompts — add some first! 🃏');
      phase = GamePhase.none;
      notifyListeners();
      return;
    }
    gameQueue = _shuffled(deck.prompts);
    currentPromptIndex = 0;
    roundResults.clear();
    timeLeft = roundDuration;
    isActionLocked = false;
    roundTeamAwarded = false;
    lastAction = null;
    phase = GamePhase.playing;
    _armTiltDetection();
    _keepScreenAwake(true);
    notifyListeners();

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      timeLeft--;
      if (timeLeft <= 10 && timeLeft > 0) {
        sound.play(GameSound.tick);
      }
      if (timeLeft <= 0) {
        timer.cancel();
      }
      notifyListeners();
      if (timeLeft <= 0) {
        finishRound();
      }
    });
  }

  bool get tiltIndicatorVisible =>
      phase == GamePhase.playing && playMode == PlayMode.forehead;

  void _armTiltDetection() {
    if (playMode != PlayMode.forehead) {
      tilt.stop();
      tiltCalibrated = false;
      return;
    }
    tiltCalibrated = false;
    _tiltWasCalibrated = false;
    tilt.start(
      handleCardAction,
      onReady: () {
        if (_disposed) return;
        tiltCalibrated = true;
        if (_tiltWasCalibrated) party.toast.show('Tilt calibrated ✓');
        _tiltWasCalibrated = true;
        notifyListeners();
      },
      onUnavailable: () {
        if (_disposed) return;
        tiltCalibrated = false;
        party.toast.show('Tilt sensor unavailable — swipe or tap instead');
        notifyListeners();
      },
    );
  }

  /// Player tapped the tilt indicator to re-read their resting pose.
  void recalibrateTilt() {
    if (!tilt.isRunning || playMode != PlayMode.forehead) return;
    party.haptics.select();
    tiltCalibrated = false;
    tilt.recalibrate();
    party.toast.show('Hold steady… re-reading your tilt 📱');
    notifyListeners();
  }

  void handleCardAction(CardStatus status) {
    if (phase != GamePhase.playing || isActionLocked) return;
    isActionLocked = true;

    final prompt = gameQueue[currentPromptIndex];
    roundResults.add(RoundResult(prompt, status));
    lastAction = status;
    actionTick++;
    sound.play(
      status == CardStatus.correct ? GameSound.correct : GameSound.pass,
    );
    if (status == CardStatus.correct) {
      party.haptics.heavy();
    } else {
      party.haptics.light();
    }
    notifyListeners();

    Future.delayed(const Duration(milliseconds: 240), () {
      if (_disposed) return;
      currentPromptIndex++;
      if (currentPromptIndex >= gameQueue.length) {
        final deck = selectedDeck;
        if (deck != null) gameQueue = _shuffled(deck.prompts);
        currentPromptIndex = 0;
      }
      isActionLocked = false;
      notifyListeners();
    });
  }

  int get roundScore =>
      roundResults.where((r) => r.status == CardStatus.correct).length;

  String get tiltHint => playMode == PlayMode.forehead
      ? 'Tilt Down / ↓ = Got It  •  Tilt Up / ↑ = Pass'
      : 'Swipe Right / → = Got It  •  Swipe Left / ← = Pass';

  void abortGame() {
    _timer?.cancel();
    _countdownVersion++;
    tilt.stop();
    tiltCalibrated = false;
    _keepScreenAwake(false);
    sound.play(GameSound.tap);
    phase = GamePhase.none;
    notifyListeners();
  }

  /// Ends the round, awards team points and moves to results.
  void finishRound() {
    _timer?.cancel();
    tilt.stop();
    tiltCalibrated = false;
    _keepScreenAwake(false);
    sound.play(GameSound.finish);
    phase = GamePhase.results;
    if (party.teamMode && !roundTeamAwarded) {
      party.activeTeam.score += roundScore;
      roundTeamAwarded = true;
    }
    party.notifyListeners();
    notifyListeners();
  }

  ({String label, Color accent, Color badgeBackground, Color border}) get rank {
    final score = roundScore;
    if (score >= 8) {
      return (
        label: 'Accra Legend 🏆',
        accent: AppColors.kenteGold,
        badgeBackground: AppColors.kenteGold.withValues(alpha: 0.20),
        border: AppColors.kenteGold.withValues(alpha: 0.50),
      );
    }
    if (score >= 5) {
      return (
        label: 'Proper Chale 🔥',
        accent: AppColors.adinkraEmerald,
        badgeBackground: AppColors.adinkraEmerald.withValues(alpha: 0.20),
        border: AppColors.adinkraEmerald.withValues(alpha: 0.50),
      );
    }
    if (score >= 2) {
      return (
        label: 'You Try Boss 👏',
        accent: AppColors.indigo300,
        badgeBackground: AppColors.electricIndigo.withValues(alpha: 0.25),
        border: AppColors.electricIndigo.withValues(alpha: 0.50),
      );
    }
    return (
      label: 'Warm Up Again 😅',
      accent: AppColors.coralRed,
      badgeBackground: AppColors.coralRed.withValues(alpha: 0.20),
      border: AppColors.coralRed.withValues(alpha: 0.40),
    );
  }

  void toggleResultItem(int index) {
    sound.play(GameSound.tap);
    final item = roundResults[index];
    final wasCorrect = item.status == CardStatus.correct;
    item.status = wasCorrect ? CardStatus.pass : CardStatus.correct;

    if (party.teamMode && roundTeamAwarded) {
      final team = party.activeTeam;
      team.score = max(0, team.score + (wasCorrect ? -1 : 1));
    }
    party.notifyListeners();
    notifyListeners();
  }

  void playAgain() {
    sound.play(GameSound.tap);
    if (party.teamMode) party.rotateActiveTeam();
    startCountdown();
  }

  void returnToDecks() {
    sound.play(GameSound.tap);
    if (party.teamMode) party.rotateActiveTeam();
    phase = GamePhase.none;
    notifyListeners();
  }

  List<String> _shuffled(List<String> items) {
    final list = List.of(items);
    list.shuffle(_random);
    return list;
  }

  @override
  void dispose() {
    _disposed = true;
    _keepScreenAwake(false);
    _timer?.cancel();
    tilt.dispose();
    _countdownVersion++;
    super.dispose();
  }
}
