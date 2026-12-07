import 'package:flutter/services.dart';

/// Central gate for tactile feedback so every impact respects the player's
/// vibration setting and never throws on devices without a vibrator.
class HapticsService {
  bool enabled = true;

  Future<void> _run(Future<void> Function() impact) async {
    if (!enabled) return;
    try {
      await impact();
    } catch (_) {
      // Vibration is a nicety; failing silently keeps the game alive.
    }
  }

  Future<void> select() => _run(HapticFeedback.selectionClick);

  Future<void> light() => _run(HapticFeedback.lightImpact);

  Future<void> medium() => _run(HapticFeedback.mediumImpact);

  Future<void> heavy() => _run(HapticFeedback.heavyImpact);
}
