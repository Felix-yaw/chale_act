import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/app_colors.dart';

/// Port of the prototype's canvas confetti: 85 tumbling rectangles that
/// fall, drift and fade out over ~165 frames.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key});

  static const List<Color> colors = [
    AppColors.kenteGold,
    AppColors.adinkraEmerald,
    AppColors.coralRed,
    AppColors.electricIndigo,
    Colors.white,
  ];

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  int _frames = 0;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _particles = List.generate(85, (_) => _Particle.random());
    _ticker = createTicker((elapsed) {
      final frames = (elapsed.inMilliseconds / 16.6).floor() + 1;
      if (frames != _frames) setState(() => _frames = frames);
      if (frames >= 166) _ticker.stop();
    });
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_frames >= 165) return const SizedBox.shrink();
    return CustomPaint(
      painter: _ConfettiPainter(particles: _particles, frames: _frames),
      size: Size.infinite,
    );
  }
}

class _Particle {
  _Particle.random()
    : x = _rnd.nextDouble(),
      y = -(20 + _rnd.nextDouble() * 160),
      w = 6 + _rnd.nextDouble() * 6,
      h = 4 + _rnd.nextDouble() * 5,
      color = ConfettiBurst.colors[_rnd.nextInt(ConfettiBurst.colors.length)],
      vx = (_rnd.nextDouble() - 0.5) * 3.5,
      vy = 2.5 + _rnd.nextDouble() * 4.5,
      rot = _rnd.nextDouble() * 360,
      vRot = (_rnd.nextDouble() - 0.5) * 10;

  static final Random _rnd = Random();

  final double x;
  double y;
  final double w;
  final double h;
  final Color color;
  final double vx;
  final double vy;
  double rot;
  final double vRot;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.particles, required this.frames});

  final List<_Particle> particles;
  final int frames;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final p in particles) {
      final x = p.x * size.width + p.vx * frames;
      final y = p.y + p.vy * frames;
      if (y > size.height + 30 || x < -30 || x > size.width + 30) continue;
      paint.color = p.color.withValues(
        alpha: (1 - frames / 160).clamp(0.0, 1.0),
      );
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rot + p.vRot * frames * pi / 180);
      canvas.translate(-p.w / 2, -p.h / 2);
      canvas.drawRect(Rect.fromLTWH(0, 0, p.w, p.h), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.frames != frames;
}
