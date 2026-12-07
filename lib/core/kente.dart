import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Repeating kente micro-strip: gold/emerald/coral/obsidian/indigo bands.
class KenteStrip extends StatelessWidget {
  const KenteStrip({super.key, this.height = 6, this.opacity = 1.0});

  final double height;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Container(
        height: height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              AppColors.kenteGold,
              AppColors.kenteGold,
              AppColors.adinkraEmerald,
              AppColors.adinkraEmerald,
              AppColors.coralRed,
              AppColors.coralRed,
              AppColors.obsidian,
              AppColors.obsidian,
              AppColors.electricIndigo,
              AppColors.electricIndigo,
            ],
            stops: [
              0,
              10 / 38,
              10 / 38,
              18 / 38,
              18 / 38,
              26 / 38,
              26 / 38,
              30 / 38,
              30 / 38,
              1,
            ],
          ),
        ),
      ),
    );
  }
}

/// Diagonal 4-color micro-pattern overlay used on hero / countdown surfaces.
class KentePatternOverlay extends StatelessWidget {
  const KentePatternOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _KentePatternPainter(), child: child);
  }
}

class _KentePatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cell = 20.0;
    final quadrants = [
      _Quad(Offset(0, 0), AppColors.kenteGold.withValues(alpha: 0.07)),
      _Quad(
        Offset(0, cell / 2),
        AppColors.adinkraEmerald.withValues(alpha: 0.07),
      ),
      _Quad(
        Offset(cell / 2, -cell / 2),
        AppColors.coralRed.withValues(alpha: 0.06),
      ),
      _Quad(
        Offset(-cell / 2, 0),
        AppColors.electricIndigo.withValues(alpha: 0.07),
      ),
    ];
    for (final q in quadrants) {
      final paint = Paint()..color = q.color;
      for (var y = -cell; y < size.height + cell; y += cell) {
        for (var x = -cell; x < size.width + cell; x += cell) {
          final path = Path();
          final o = Offset(x, y) + q.offset;
          path.moveTo(o.dx, o.dy);
          path.lineTo(o.dx + cell / 2, o.dy);
          path.lineTo(o.dx, o.dy + cell / 2);
          path.close();
          path.moveTo(o.dx + cell, o.dy + cell);
          path.lineTo(o.dx + cell / 2, o.dy + cell);
          path.lineTo(o.dx + cell, o.dy + cell / 2);
          path.close();
          canvas.drawPath(path, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Quad {
  const _Quad(this.offset, this.color);
  final Offset offset;
  final Color color;
}

/// Soft radial ambient background (indigo top-left, gold bottom-right).
class StudioBackground extends StatelessWidget {
  const StudioBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, 0),
          radius: 1.2,
          colors: [Color(0xFF121524), AppColors.background],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            left: -60,
            top: -60,
            child: _blob(AppColors.electricIndigo.withValues(alpha: 0.16), 300),
          ),
          Positioned(
            right: -70,
            bottom: -50,
            child: _blob(AppColors.kenteGold.withValues(alpha: 0.12), 300),
          ),
          child,
        ],
      ),
    );
  }

  static Widget _blob(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}
