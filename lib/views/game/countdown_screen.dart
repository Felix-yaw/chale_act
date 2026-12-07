import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/kente.dart';
import '../../state/game_provider.dart';

class CountdownScreen extends StatelessWidget {
  const CountdownScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final stepIndex = game.countdownStep.clamp(
      0,
      GameProvider.countdownSteps.length - 1,
    );
    final step = GameProvider.countdownSteps[stepIndex];
    return Positioned.fill(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) game.abortGame();
        },
        child: TweenAnimationBuilder<Color?>(
          key: ValueKey(game.phase),
          tween: ColorTween(end: step.bg),
          duration: const Duration(milliseconds: 420),
          builder: (context, color, _) => ColoredBox(
            color: color ?? step.bg,
            child: KentePatternOverlay(
              child: SafeArea(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        game.countdownHint.toUpperCase(),
                        style: AppTheme.body(12, FontWeight.w700).copyWith(
                          letterSpacing: 1.6,
                          color: Colors.white.withValues(alpha: 0.90),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    _PulsingNumber(
                      key: ValueKey(stepIndex),
                      value: step.num,
                      fontSize: (MediaQuery.sizeOf(context).height * 0.34)
                          .clamp(72.0, 140.0),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      step.hype,
                      style: AppTheme.display(24, FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mirrors the prototype's `countdownPulse` keyframes (850ms).
class _PulsingNumber extends StatelessWidget {
  const _PulsingNumber({super.key, required this.value, this.fontSize = 140});

  final String value;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(value),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 850),
      curve: const Interval(0, 1),
      builder: (context, t, child) {
        final (scale, opacity) = switch (t) {
          < 0.45 => (
            0.4 + (1.15 - 0.4) * (t / 0.45),
            (t / 0.45).clamp(0.0, 1.0),
          ),
          < 0.85 => (1.15 + (0.98 - 1.15) * ((t - 0.45) / 0.40), 1.0),
          _ => (
            0.98 + (1.05 - 0.98) * ((t - 0.85) / 0.15),
            1.0 - 0.05 * ((t - 0.85) / 0.15),
          ),
        };
        return Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: scale,
            child: Text(
              value,
              style: AppTheme.display(fontSize, FontWeight.w900).copyWith(
                height: 1,
                shadows: const [
                  Shadow(
                    color: Colors.black38,
                    blurRadius: 25,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      child: null,
    );
  }
}
