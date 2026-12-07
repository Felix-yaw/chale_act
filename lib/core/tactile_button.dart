import 'package:flutter/material.dart';

import 'app_colors.dart';

enum TactileVariant { gold, emerald, coral, indigo, surface }

class TactileButton extends StatefulWidget {
  const TactileButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.variant = TactileVariant.gold,
    this.borderRadius = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    this.expand = false,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final TactileVariant variant;
  final double borderRadius;
  final EdgeInsets padding;
  final bool expand;

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  bool _pressed = false;

  ({List<Color> face, Color depth, Color glow}) get _palette {
    switch (widget.variant) {
      case TactileVariant.gold:
        return (
          face: const [AppColors.kenteGoldLight, AppColors.kenteGold],
          depth: AppColors.kenteGoldDark,
          glow: AppColors.kenteGold.withValues(alpha: 0.25),
        );
      case TactileVariant.emerald:
        return (
          face: const [AppColors.emeraldLight, AppColors.adinkraEmerald],
          depth: AppColors.emeraldDark,
          glow: AppColors.adinkraEmerald.withValues(alpha: 0.28),
        );
      case TactileVariant.coral:
        return (
          face: const [AppColors.coralLight, AppColors.coralRed],
          depth: AppColors.coralDark,
          glow: AppColors.coralRed.withValues(alpha: 0.28),
        );
      case TactileVariant.indigo:
        return (
          face: const [AppColors.indigoLight, AppColors.electricIndigo],
          depth: AppColors.indigoDark,
          glow: AppColors.electricIndigo.withValues(alpha: 0.30),
        );
      case TactileVariant.surface:
        return (
          face: const [AppColors.elevated, AppColors.elevated],
          depth: const Color(0xFF141726),
          glow: Colors.transparent,
        );
    }
  }

  void _setPressed(bool value) {
    if (widget.onPressed == null) return;
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    final radius = BorderRadius.circular(widget.borderRadius);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          width: widget.expand ? double.infinity : null,
          transform: Matrix4.translationValues(0, _pressed ? 4 : 0, 0),
          padding: widget.padding,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: palette.face,
            ),
            boxShadow: [
              BoxShadow(
                color: palette.depth,
                offset: Offset(0, _pressed ? 1 : 5),
                blurRadius: _pressed ? 0 : 0,
              ),
              if (palette.glow != Colors.transparent)
                BoxShadow(
                  color: palette.glow,
                  offset: const Offset(0, 10),
                  blurRadius: 20,
                ),
            ],
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: switch (widget.variant) {
                TactileVariant.gold => AppColors.obsidian,
                TactileVariant.emerald => const Color(0xFF06211A),
                _ => Colors.white,
              },
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Scales its child briefly on tap, mirroring `active:scale-95`.
class TapScaleBox extends StatefulWidget {
  const TapScaleBox({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<TapScaleBox> createState() => _TapScaleBoxState();
}

class _TapScaleBoxState extends State<TapScaleBox> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1,
        duration: const Duration(milliseconds: 90),
        child: widget.child,
      ),
    );
  }
}
