import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/kente.dart';

/// Cold-start brand intro: the kente strip draws open, the mask card pops,
/// then "CHALE" slides in and "ACT!" punches in gold. Tap anywhere to skip;
/// honour-reduced-motion users land straight on the home shell.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  static const Key screenKey = Key('intro-screen');

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _total = Duration(milliseconds: 2000);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _total,
  );

  late final Animation<double> _strip = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.00, 0.22, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _mask = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.10, 0.34, curve: Curves.easeOutBack),
  );
  late final Animation<double> _chale = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.28, 0.50, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _act = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.44, 0.66, curve: Curves.easeOutBack),
  );
  late final Animation<double> _subtitle = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.62, 0.80, curve: Curves.easeOut),
  );
  late final Animation<double> _footer = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.70, 0.90, curve: Curves.easeOutCubic),
  );

  bool _finished = false;
  bool _started = false;

  // MediaQuery can't be read from initState, so kick off on first build.
  void _maybeStart() {
    if (_started) return;
    _started = true;
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
    } else {
      _controller.forward().whenComplete(_finish);
    }
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onDone();
  }

  void _skip() {
    _controller.stop();
    _finish();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _maybeStart();
    return GestureDetector(
      onTap: _skip,
      behavior: HitTestBehavior.opaque,
      child: StudioBackground(
        child: SafeArea(
          child: Column(
            children: [
              SizedBox(height: MediaQuery.sizeOf(context).height * 0.10),
              FractionallySizedBox(
                widthFactor: _strip.value,
                child: const KenteStrip(height: 6),
              ),
              const Spacer(),
              ScaleTransition(
                scale: _mask,
                child: Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.heroMid, AppColors.heroDeep],
                    ),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: AppColors.kenteGold.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.electricIndigo.withValues(alpha: 0.45),
                        blurRadius: 40,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text(
                      '🎬',
                      style: TextStyle(fontSize: 50, height: 1),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 26),
              Semantics(
                label: 'Chale Act!',
                excludeSemantics: true,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Opacity(
                      opacity: _chale.value,
                      child: Transform.translate(
                        offset: Offset((1 - _chale.value) * -36, 0),
                        child: Text(
                          'CHALE',
                          style: AppTheme.display(
                            46,
                            FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Transform.rotate(
                      angle: (1 - _act.value) * 0.14,
                      child: Transform.scale(
                        scale: 0.5 + _act.value * 0.5,
                        child: Text(
                          'ACT!',
                          style: AppTheme.display(
                            46,
                            FontWeight.w900,
                            color: AppColors.kenteGold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Opacity(
                opacity: _subtitle.value,
                child: Transform.translate(
                  offset: Offset(0, (1 - _subtitle.value) * 14),
                  child: Text(
                    'GHANAIAN CHARADES · PARTY EDITION',
                    style: AppTheme.body(
                      11,
                      FontWeight.w700,
                      color: AppColors.slate400,
                    ).copyWith(letterSpacing: 3),
                  ),
                ),
              ),
              const Spacer(),
              FractionallySizedBox(
                widthFactor: _footer.value,
                child: const KenteStrip(height: 8),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
