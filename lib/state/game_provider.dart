import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../core/app_colors.dart';
import '../models/accelerometer_sample.dart';
import '../models/deck.dart';
import '../models/party.dart';
import '../services/head_tilt_tracker.dart';
import '../services/motion_service.dart';
import '../services/sound_service.dart';
import '../services/tilt_gesture_detector.dart';
import 'party_provider.dart';

enum GamePhase { none, setup, countdown, playing, results }

/// Round controller with the exact Charades GameViewModel shape, which is
/// why that app has zero tap-time freezes or crashes:
///
/// * ONE 1 Hz ticker drives the countdown AND the round clock — there is no
///   async/await countdown loop that can survive a transition.
/// * Got It / Pass / tilt are pure synchronous state swaps (the charades
///   `markGuessed`/`pass` shape): record, advance, notify — finished inside
///   the tap frame. No action lock, no `Future.delayed` mutator, no awaited
///   platform call, so no queued work can ever land after a transition.
/// * Every transition cancels the ticker; every entry point checks the
///   phase, so a stale snapshot is a no-op instead of corrupt state.
class GameProvider extends ChangeNotifier {
  GameProvider(this.party, this.sound, {MotionService? motionService})
    : motion = motionService ?? createDefaultMotionService();

  final PartyProvider party;
  final SoundService sound;
  final MotionService motion;
  final HeadTiltTracker _tilt = HeadTiltTracker();
  StreamSubscription<AccelerometerSample>? _tiltSubscription;
  final Random _random = Random();

  GamePhase phase = GamePhase.none;

  Deck? selectedDeck;
  int roundDuration = 60;
  PlayMode playMode = PlayMode.forehead;

  // Countdown state (0-based index into countdownSteps), advanced by the
  // shared ticker at 1 Hz exactly like the charades get-ready clock.
  int countdownStep = 0;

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
  bool roundTeamAwarded = false;

  // Transient feedback signals for the view layer (synchronous bumps).
  int actionTick = 0;
  CardStatus? lastAction;

  // Forehead-tilt status for the HUD indicator.
  bool tiltCalibrated = false;
  bool _tiltWasCalibrated = false;

  Timer? _ticker;
  bool _disposed = false;

  String get countdownHint => playMode == PlayMode.forehead
      ? '📱 Place Phone on Forehead!'
      : '🎭 Get Ready to Act It Out!';

  bool get isTeamMode => party.teamMode;

  /// The phone lives on a forehead mid-round; the screen must not sleep.
  void _keepScreenAwake(bool awake) {
    // Platforms without wakelock support simply let the screen sleep. The
    // call may throw synchronously once the plugin is detached at shutdown.
    try {
      WakelockPlus.toggle(enable: awake).catchError((_) {});
    } catch (_) {}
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

  /// Starts the get-ready clock with the charades single-ticker driver:
  /// step, tick, step, tick, playing — all inside one Timer.periodic.
  void startCountdown() {
    closeSetup();
    final deck = selectedDeck;
    if (deck == null) {
      notifyListeners();
      return;
    }
    if (deck.prompts.isEmpty) {
      party.toast.show('That deck has no prompts — add some first! 🃏');
      notifyListeners();
      return;
    }
    gameQueue = _shuffled(deck.prompts);
    currentPromptIndex = 0;
    roundResults.clear();
    timeLeft = roundDuration;
    roundTeamAwarded = false;
    lastAction = null;
    countdownStep = 0;
    phase = GamePhase.countdown;
    _tilt.reset();
    tiltCalibrated = false;
    _tiltWasCalibrated = false;
    _syncTiltSubscription();
    _keepScreenAwake(true);
    // Cues are synthesized on a background isolate and loaded into native
    // memory now (during the countdown) so no input path ever waits on or
    // creates audio resources.
    unawaited(sound.preload());
    sound.play(GameSound.countdown);
    party.haptics.light();
    notifyListeners();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), _onTick);
  }

  void _onTick(Timer timer) {
    if (_disposed) {
      timer.cancel();
      return;
    }
    if (phase == GamePhase.countdown) {
      countdownStep++;
      if (countdownStep >= countdownSteps.length) {
        phase = GamePhase.playing;
        sound.play(GameSound.go);
        party.haptics.heavy();
        _syncTiltSubscription();
      } else {
        sound.play(GameSound.countdown);
        party.haptics.light();
      }
      notifyListeners();
      return;
    }
    if (phase == GamePhase.playing) {
      timeLeft--;
      if (timeLeft <= 10 && timeLeft > 0) {
        sound.play(GameSound.tick);
      }
      if (timeLeft <= 0) {
        finishRound();
        return;
      }
      notifyListeners();
    }
  }

  bool get tiltIndicatorVisible =>
      phase == GamePhase.playing && playMode == PlayMode.forehead;

  /// Which physical pitch scores, for the button sub-labels.
  bool get tiltUpIsGotIt => !party.reverseTilt;

  /// Sensors are only listened to while a forehead round is live — the
  /// Charades-app subscription rule. No subscription means no background
  /// callbacks anywhere else in the app.
  void _syncTiltSubscription() {
    final shouldListen =
        playMode == PlayMode.forehead && phase == GamePhase.playing;
    if (shouldListen && _tiltSubscription == null) {
      _tiltSubscription = motion.samples.listen(_onTiltSample);
    } else if (!shouldListen) {
      _tiltSubscription?.cancel();
      _tiltSubscription = null;
    }
  }

  void _onTiltSample(AccelerometerSample sample) {
    if (_disposed || phase != GamePhase.playing) return;
    // The tracker captures the hold-pose "up" direction from gravity, so the
    // gesture frames correctly in portrait and both landscape edges.
    final direction = _tilt.processSample(
      sample.x,
      sample.y,
      sample.z,
      sample.timestamp,
    );
    if (!tiltCalibrated && _tilt.isCalibrated) {
      // The averaged window locked the hold pose.
      tiltCalibrated = true;
      if (_tiltWasCalibrated) party.toast.show('Tilt calibrated ✓');
      _tiltWasCalibrated = true;
      notifyListeners();
    }
    // Charades' reverseGestures rule: the mapping itself is a preference,
    // so anyone whose neck (or phone mount) works the other way can flip
    // it in the setup sheet instead of fighting the sensor.
    final upIsGotIt = !party.reverseTilt;
    if (direction == TiltDirection.up) {
      handleCardAction(upIsGotIt ? CardStatus.correct : CardStatus.pass);
    } else if (direction == TiltDirection.down) {
      handleCardAction(upIsGotIt ? CardStatus.pass : CardStatus.correct);
    }
  }

  /// Player tapped the tilt indicator to re-read their resting pose.
  void recalibrateTilt() {
    if (_tiltSubscription == null || playMode != PlayMode.forehead) return;
    party.haptics.select();
    tiltCalibrated = false;
    _tilt.reset();
    party.toast.show('Hold steady… re-reading your tilt 📱');
    notifyListeners();
  }

  /// The charades `markGuessed`/`pass` pair fused into one: guard on the
  /// machine, record, advance the queue, notify. Everything happens inside
  /// the tap frame; nothing is scheduled for later, so nothing can crash
  /// or freeze a subsequent state. The queue reshuffles when exhausted, so
  /// a round only ever ends via the clock or the player.
  void handleCardAction(CardStatus status) {
    if (phase != GamePhase.playing || gameQueue.isEmpty) return;
    final prompt = gameQueue[currentPromptIndex % gameQueue.length];
    roundResults.add(RoundResult(prompt, status));
    lastAction = status;
    actionTick++;
    currentPromptIndex++;
    if (currentPromptIndex >= gameQueue.length) {
      final deck = selectedDeck;
      if (deck != null) gameQueue = _shuffled(deck.prompts);
      currentPromptIndex = 0;
    }
    sound.play(
      status == CardStatus.correct ? GameSound.correct : GameSound.pass,
    );
    if (status == CardStatus.correct) {
      party.haptics.heavy();
    } else {
      party.haptics.light();
    }
    notifyListeners();
  }

  int get roundScore =>
      roundResults.where((r) => r.status == CardStatus.correct).length;

  String get tiltHint => playMode == PlayMode.forehead
      ? (party.reverseTilt
            ? 'Tilt Up / ↑ = Pass  •  Tilt Down / ↓ = Got It'
            : 'Tilt Up / ↑ = Got It  •  Tilt Down / ↓ = Pass')
      : 'Swipe Right / → = Got It  •  Swipe Left / ← = Pass';

  void abortGame() {
    // Only a live countdown/round can be aborted; a one-frame-stale
    // PopScope snapshot calling this must be a no-op.
    if (phase != GamePhase.countdown && phase != GamePhase.playing) return;
    _ticker?.cancel();
    phase = GamePhase.none;
    _syncTiltSubscription();
    tiltCalibrated = false;
    _keepScreenAwake(false);
    sound.play(GameSound.tap);
    notifyListeners();
  }

  /// Ends the round, awards team points and moves to results. Idempotent
  /// by phase guard: the clock and the back button may both race here.
  void finishRound() {
    if (phase != GamePhase.countdown && phase != GamePhase.playing) return;
    _ticker?.cancel();
    phase = GamePhase.results;
    _syncTiltSubscription();
    tiltCalibrated = false;
    _keepScreenAwake(false);
    sound.play(GameSound.finish);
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
    // A stale ListView can hand us an index past a shrinking list.
    if (index < 0 || index >= roundResults.length) return;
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
    _ticker?.cancel();
    _syncTiltSubscription();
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
    _ticker?.cancel();
    _ticker = null;
    _tiltSubscription?.cancel();
    _tiltSubscription = null;
    super.dispose();
  }
}
