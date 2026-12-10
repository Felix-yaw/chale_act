import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/kente.dart';
import '../../core/pulse_dot.dart';
import '../../core/tactile_button.dart';
import '../../models/party.dart';
import '../../state/game_provider.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  GameProvider? _game;
  int _seenActionTick = 0;
  bool _flashVisible = false;
  CardStatus? _flashStatus;
  Timer? _flashTimer;
  final List<int> _floatingBadges = [];
  int _badgeId = 0;

  @override
  void initState() {
    super.initState();
    _game = context.read<GameProvider>();
    _seenActionTick = _game!.actionTick;
    _game!.addListener(_onGameChanged);
  }

  void _onGameChanged() {
    final game = _game;
    if (game == null || !mounted) return;
    if (game.actionTick == _seenActionTick) return;
    _seenActionTick = game.actionTick;
    final status = game.lastAction;
    if (status != null) _onAction(status);
  }

  @override
  void dispose() {
    _game?.removeListener(_onGameChanged);
    _flashTimer?.cancel();
    super.dispose();
  }

  void _onAction(CardStatus status) {
    setState(() {
      _flashVisible = true;
      _flashStatus = status;
    });
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 240), () {
      if (mounted) setState(() => _flashVisible = false);
    });
    if (status == CardStatus.correct) {
      _badgeId++;
      final id = _badgeId;
      setState(() => _floatingBadges.add(id));
      Timer(const Duration(milliseconds: 760), () {
        if (mounted) setState(() => _floatingBadges.remove(id));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Narrow selects: the round timer notifies every second, but only the
    // HUD cares. Rebuilding the whole screen per tick kept the (merged)
    // platform/UI thread hot enough to starve input and ANR the app.
    final game = context.read<GameProvider>();
    final prompt = context.select<GameProvider, String>(
      (g) => g.gameQueue.isEmpty
          ? ''
          : g.gameQueue[g.currentPromptIndex % g.gameQueue.length],
    );
    final size = MediaQuery.sizeOf(context);
    // Landscape is how the game is actually played (phone held between
    // players): give the card the stage and park the buttons in a
    // thumb-reachable side column.
    final sideControls = size.width > 560 && size.width >= size.height;
    void onPass() => game.handleCardAction(CardStatus.pass);
    void onGotIt() => game.handleCardAction(CardStatus.correct);
    final stage = Expanded(
      child: RepaintBoundary(
        child: _PromptStage(key: ValueKey(prompt), prompt: prompt, game: game),
      ),
    );
    return Positioned.fill(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) game.abortGame();
        },
        child: ColoredBox(
          color: AppColors.obsidian,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Stack(
                children: [
                  Column(
                    children: [
                      RepaintBoundary(child: _Hud(game: game)),
                      if (sideControls)
                        Expanded(
                          child: Row(
                            children: [
                              stage,
                              const SizedBox(width: 14),
                              SizedBox(
                                width: 200,
                                child: RepaintBoundary(
                                  child: _GameControlsColumn(
                                    onPass: onPass,
                                    onGotIt: onGotIt,
                                    upIsGotIt: game.tiltUpIsGotIt,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        stage,
                        RepaintBoundary(
                          child: _GameControls(
                            onPass: onPass,
                            onGotIt: onGotIt,
                          ),
                        ),
                      ],
                    ],
                  ),
                  for (final id in _floatingBadges)
                    _FloatingPlusOne(key: ValueKey(id)),
                  IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: _flashVisible ? 1 : 0,
                      duration: const Duration(milliseconds: 140),
                      child: ColoredBox(
                        color: _flashStatus == CardStatus.correct
                            ? AppColors.adinkraEmerald.withValues(alpha: 0.88)
                            : AppColors.coralRed.withValues(alpha: 0.85),
                        child: Center(
                          child: Text(
                            _flashStatus == CardStatus.correct
                                ? 'GOT IT! 🎉'
                                : 'PASS ⏭️',
                            style: AppTheme.display(44, FontWeight.w900)
                                .copyWith(
                                  letterSpacing: 2,
                                  shadows: const [
                                    Shadow(
                                      color: Colors.black26,
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TiltStatusChip extends StatelessWidget {
  const _TiltStatusChip({required this.game});

  final GameProvider game;

  @override
  Widget build(BuildContext context) {
    final calibrated = context.select<GameProvider, bool>(
      (g) => g.tiltCalibrated,
    );
    final color = calibrated ? AppColors.adinkraEmerald : AppColors.kenteGold;
    return TapScaleBox(
      onTap: game.recalibrateTilt,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Pulse only while calibrating: once tilt is live the steady
            // dot keeps the frame loop idle between timer ticks.
            PulseDot(color: color, size: 7, animate: !calibrated),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                calibrated
                    ? 'Tilt live — tap to recalibrate'
                    : 'Calibrating tilt… hold still',
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: 'Jakarta',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  const _Hud({required this.game});

  final GameProvider game;

  @override
  Widget build(BuildContext context) {
    // The HUD is the only part of the screen that changes every second —
    // select just its data so timer ticks don't rebuild the round UI.
    final timeLeft = context.select<GameProvider, int>((g) => g.timeLeft);
    final roundDuration = context.select<GameProvider, int>(
      (g) => g.roundDuration,
    );
    final roundScore = context.select<GameProvider, int>((g) => g.roundScore);
    final urgent = timeLeft <= 10;
    final warning = !urgent && timeLeft <= (roundDuration * 0.4).floor();
    final accent = urgent
        ? AppColors.coralRed
        : warning
        ? AppColors.orange400
        : AppColors.kenteGold;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TapScaleBox(
              onTap: game.abortGame,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '✕',
                  style: AppTheme.body(
                    15,
                    FontWeight.w700,
                    color: AppColors.slate300,
                  ),
                ),
              ),
            ),
            _UrgentPulse(
              active: urgent,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: urgent
                      ? AppColors.coralRed.withValues(alpha: 0.20)
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: accent, width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black38,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('⏱️', style: TextStyle(fontSize: 13)),
                    const SizedBox(width: 8),
                    Text(
                      '$timeLeft',
                      style: AppTheme.display(
                        24,
                        FontWeight.w900,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.adinkraEmerald.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: AppColors.adinkraEmerald.withValues(alpha: 0.40),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'PTS',
                    style: AppTheme.body(
                      10,
                      FontWeight.w700,
                      color: AppColors.adinkraEmerald,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$roundScore',
                    style: AppTheme.display(17, FontWeight.w900),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final fraction = (timeLeft / roundDuration).clamp(0.0, 1.0);
            return Container(
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(999),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: fraction),
                  duration: const Duration(milliseconds: 1000),
                  curve: Curves.linear,
                  builder: (context, value, _) => FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: value,
                    child: Container(color: accent),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _UrgentPulse extends StatefulWidget {
  const _UrgentPulse({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_UrgentPulse> createState() => _UrgentPulseState();
}

class _UrgentPulseState extends State<_UrgentPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  @override
  void didUpdateWidget(covariant _UrgentPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.active && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.scale(
        scale: widget.active ? 1 + 0.08 * _controller.value : 1,
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _PromptStage extends StatefulWidget {
  const _PromptStage({super.key, required this.prompt, required this.game});

  final String prompt;
  final GameProvider game;

  @override
  State<_PromptStage> createState() => _PromptStageState();
}

class _PromptStageState extends State<_PromptStage> {
  Offset? _dragStart;

  void _handleSwipeEnd(Offset end) {
    final start = _dragStart;
    _dragStart = null;
    if (start == null) return;
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    if (dx.abs() < 40 && dy.abs() < 40) return;
    if (dx.abs() > dy.abs()) {
      widget.game.handleCardAction(
        dx > 0 ? CardStatus.correct : CardStatus.pass,
      );
    } else {
      widget.game.handleCardAction(
        dy > 0 ? CardStatus.correct : CardStatus.pass,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final deck = widget.game.selectedDeck;
    final viewport = MediaQuery.sizeOf(context);
    final compact = viewport.height < 430;
    final cardMinHeight = (viewport.height * 0.34).clamp(110.0, 320.0);
    final promptSize = compact
        ? 22.0
        : viewport.width > 700
        ? 36.0
        : 30.0;
    Widget stage = Container(
      constraints: BoxConstraints(minHeight: cardMinHeight),
      padding: EdgeInsets.all(compact ? 14 : 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.surface, AppColors.cardBottom],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
          width: 2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 16,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const KenteStrip(height: 6, opacity: 0.9),
            if (deck != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.elevated,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(deck.emoji, style: const TextStyle(fontSize: 12)),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        deck.title,
                        style: AppTheme.body(
                          11,
                          FontWeight.w700,
                          color: AppColors.slate300,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Text(
                    widget.prompt,
                    style: AppTheme.display(promptSize, FontWeight.w900),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
            Text(
              widget.game.tiltHint,
              style: AppTheme.body(
                11,
                FontWeight.w600,
                color: AppColors.slate400,
              ),
              textAlign: TextAlign.center,
            ),
            if (widget.game.playMode == PlayMode.forehead) ...[
              const SizedBox(height: 8),
              _TiltStatusChip(game: widget.game),
            ],
          ],
        ),
      ),
    );
    // The card flies in fresh on every action (the charades instant-swap
    // rule): the queue advance is synchronous, so there is no exit phase
    // and no timed animation racing a state transition.
    stage = _CardFlyIn(child: stage);
    return Center(
      child: Listener(
        onPointerDown: (event) => _dragStart = event.position,
        onPointerUp: (event) => _handleSwipeEnd(event.position),
        onPointerCancel: (_) => _dragStart = null,
        child: stage,
      ),
    );
  }
}

/// `cardEnter` keyframe: translateY(28) scale(.92) fade → settle (280ms back-out).
class _CardFlyIn extends StatelessWidget {
  const _CardFlyIn({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutBack,
      builder: (context, t, inner) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 28 * (1 - t)),
          child: Transform.scale(scale: 0.92 + 0.08 * t, child: inner),
        ),
      ),
      child: child,
    );
  }
}

/// Floating "+1" that drifts up and fades (floatUpFade, 750ms).
class _FloatingPlusOne extends StatelessWidget {
  const _FloatingPlusOne({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 750),
          curve: Curves.easeOut,
          builder: (context, t, _) {
            final (dy, scale, opacity) = switch (t) {
              < 0.25 => (0.0, 0.7 + (1.2 - 0.7) * (t / 0.25), t / 0.25),
              _ => (
                -18.0 - 52.0 * ((t - 0.25) / 0.75),
                1.2 - 0.2 * ((t - 0.25) / 0.75),
                1.0 - ((t - 0.25) / 0.75),
              ),
            };
            return Align(
              alignment: Alignment.center,
              child: Transform.translate(
                offset: Offset(0, dy),
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: opacity.clamp(0.0, 1.0),
                    child: Text(
                      '+1',
                      style: AppTheme.display(
                        48,
                        FontWeight.w900,
                        color: AppColors.kenteGold,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GameControlsColumn extends StatelessWidget {
  const _GameControlsColumn({
    required this.onPass,
    required this.onGotIt,
    required this.upIsGotIt,
  });

  final VoidCallback onPass;
  final VoidCallback onGotIt;
  final bool upIsGotIt;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: TactileButton(
            variant: TactileVariant.emerald,
            borderRadius: 18,
            expand: true,
            padding: const EdgeInsets.symmetric(vertical: 8),
            onPressed: onGotIt,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'GOT IT!',
                    style: AppTheme.display(18, FontWeight.w900),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    upIsGotIt ? 'Tilt up / +1' : 'Tilt down / +1',
                    style: AppTheme.body(
                      9,
                      FontWeight.w700,
                      color: Color(0xFF06211A),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: TactileButton(
            variant: TactileVariant.coral,
            borderRadius: 18,
            expand: true,
            padding: const EdgeInsets.symmetric(vertical: 8),
            onPressed: onPass,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('PASS', style: AppTheme.display(18, FontWeight.w900)),
                const SizedBox(height: 2),
                Text(
                  upIsGotIt ? 'Tilt down / skip' : 'Tilt up / skip',
                  style: AppTheme.body(
                    9,
                    FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GameControls extends StatelessWidget {
  const _GameControls({required this.onPass, required this.onGotIt});

  final VoidCallback onPass;
  final VoidCallback onGotIt;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4, top: 16),
      child: Row(
        children: [
          Expanded(
            child: TactileButton(
              variant: TactileVariant.coral,
              borderRadius: 18,
              padding: const EdgeInsets.symmetric(vertical: 14),
              onPressed: onPass,
              child: Column(
                children: [
                  Text('PASS', style: AppTheme.display(19, FontWeight.w900)),
                  const SizedBox(height: 2),
                  Text(
                    '↑ Swipe Up / Skip',
                    style: AppTheme.body(
                      10,
                      FontWeight.w600,
                    ).copyWith(color: Colors.white.withValues(alpha: 0.85)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: TactileButton(
              variant: TactileVariant.emerald,
              borderRadius: 18,
              padding: const EdgeInsets.symmetric(vertical: 14),
              onPressed: onGotIt,
              child: Column(
                children: [
                  Text('GOT IT!', style: AppTheme.display(19, FontWeight.w900)),
                  const SizedBox(height: 2),
                  Text(
                    '↓ Swipe Down / +1',
                    style: AppTheme.body(
                      10,
                      FontWeight.w700,
                      color: const Color(0xFF06211A).withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
