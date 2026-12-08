import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Shared content column width for phone layouts. Everything the phone-first
/// design centers around (tabs, header, nav, sheets) caps here.
const double kContentMaxWidth = 520;

/// On a genuinely wide canvas (landscape phone, tablet, foldable) the UI
/// spreads across the real screen instead of keeping the narrow phone
/// column; this is only the tablet safety cap for text measure.
const double kWideContentMaxWidth = 960;

/// True when the viewport is landscape-ish and wide enough that content
/// should flow edge to edge rather than center as a phone-width column.
bool isWideViewport(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width > size.height && size.width > 560;
}

/// The content cap to use for the current viewport.
double contentMaxWidth(BuildContext context) =>
    isWideViewport(context) ? kWideContentMaxWidth : kContentMaxWidth;

/// Constrains content width on wide viewports (landscape, tablets) and keeps
/// the phone-first design centered instead of stretched edge to edge.
class MaxWidth extends StatelessWidget {
  const MaxWidth({super.key, required this.maxWidth, required this.child});

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}

/// Same width cap as [MaxWidth] but centered vertically with the incoming
/// height constraints passed through untouched, so children containing
/// [Expanded]/[Flexible] keep working (results screen, sheets).
class CenteredWidth extends StatelessWidget {
  const CenteredWidth({super.key, required this.maxWidth, required this.child});

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Fall back to the cap itself if a future parent ever offers
        // unbounded width, instead of asserting on double.infinity.
        final width = constraints.hasBoundedWidth
            ? math.min(constraints.maxWidth, maxWidth)
            : maxWidth;
        return Center(
          child: SizedBox(width: width, child: child),
        );
      },
    );
  }
}
