import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_theme.dart';
import '../../../core/max_width.dart';
import '../../../core/tactile_button.dart';
import '../../../models/deck.dart';
import '../../../models/party.dart';
import '../../../state/game_provider.dart';
import '../../../state/party_provider.dart';

Future<void> openDeckSetup(BuildContext context, Deck deck) {
  context.read<GameProvider>().openSetup(deck);
  return showSetupSheet(context);
}

Future<void> showSetupSheet(BuildContext context) {
  final game = context.read<GameProvider>();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.70),
    isScrollControlled: true,
    enableDrag: false,
    builder: (_) => ChangeNotifierProvider<GameProvider>.value(
      value: game,
      child: const SetupSheet(),
    ),
  ).whenComplete(() {
    if (game.phase == GamePhase.setup) game.closeSetup();
  });
}

class SetupSheet extends StatelessWidget {
  const SetupSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final party = context.watch<PartyProvider>();
    final deck = game.selectedDeck;
    if (deck == null) return const SizedBox.shrink();
    final team = party.activeTeam;
    // The bottom sheet route removes bottom view padding from MediaQuery,
    // so sizeOf can over-report; measure the real screen via the view.
    final screen =
        View.of(context).physicalSize.height /
        View.of(context).devicePixelRatio;
    final maxHeight =
        (screen > 0 ? screen : MediaQuery.sizeOf(context).height) * 0.84;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: CenteredWidth(
          maxWidth: kContentMaxWidth,
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(maxHeight: maxHeight),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              border: Border.all(color: Colors.white24),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 48,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: AppColors.elevated,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.15),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          deck.emoji,
                          style: const TextStyle(fontSize: 34),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.kenteGold.withValues(
                                      alpha: 0.20,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    deck.difficulty.toUpperCase(),
                                    style: AppTheme.body(
                                      10,
                                      FontWeight.w800,
                                      color: AppColors.kenteGold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${deck.prompts.length} Cards',
                                  style: AppTheme.body(
                                    12,
                                    FontWeight.w600,
                                    color: AppColors.slate400,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              deck.title,
                              style: AppTheme.display(20, FontWeight.w900),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              deck.description,
                              style: AppTheme.body(
                                12,
                                FontWeight.w500,
                                color: AppColors.slate400,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (party.teamMode) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.electricIndigo.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.electricIndigo.withValues(
                            alpha: 0.40,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text.rich(
                            TextSpan(
                              text: 'Playing for: ',
                              style: AppTheme.body(
                                12,
                                FontWeight.w700,
                                color: AppColors.indigo200,
                              ),
                              children: [
                                TextSpan(
                                  text: '${team.emoji} ${team.name}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.kenteGold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: game.switchActiveTeamFromSheet,
                            child: Text(
                              'Switch',
                              style: AppTheme.body(
                                11,
                                FontWeight.w700,
                              ).copyWith(decoration: TextDecoration.underline),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    'Round Timer',
                    style: AppTheme.body(
                      12,
                      FontWeight.w700,
                      color: AppColors.slate300,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final seconds in const [30, 60, 90]) ...[
                        Expanded(
                          child: _TimerOption(
                            label: '${seconds}s',
                            selected: game.roundDuration == seconds,
                            onTap: () => game.selectTimer(seconds),
                          ),
                        ),
                        if (seconds != 90) const SizedBox(width: 10),
                      ],
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Play Style',
                    style: AppTheme.body(
                      12,
                      FontWeight.w700,
                      color: AppColors.slate300,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _ModeOption(
                          emoji: '📱',
                          title: 'Forehead Tilt',
                          subtitle: 'Hold on forehead; friends act!',
                          selected: game.playMode == PlayMode.forehead,
                          onTap: () => game.selectMode(PlayMode.forehead),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ModeOption(
                          emoji: '🎭',
                          title: 'Act It Out',
                          subtitle: 'Read card & mime for squad!',
                          selected: game.playMode == PlayMode.act,
                          onTap: () => game.selectMode(PlayMode.act),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (game.playMode == PlayMode.forehead) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.elevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '🔃 Reverse tilt controls',
                                  style: AppTheme.body(
                                    12,
                                    FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  party.reverseTilt
                                      ? 'Nod down = GOT IT • Tip up = PASS'
                                      : 'Tip up = GOT IT • Nod down = PASS',
                                  style: AppTheme.body(
                                    10,
                                    FontWeight.w600,
                                    color: AppColors.slate400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: party.reverseTilt,
                            onChanged: party.setReverseTilt,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  TactileButton(
                    expand: true,
                    borderRadius: 18,
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    onPressed: () {
                      Navigator.of(context).pop();
                      game.startCountdown();
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'START ROUND',
                          style: AppTheme.display(
                            16,
                            FontWeight.w900,
                          ).copyWith(letterSpacing: 0.6),
                        ),
                        const SizedBox(width: 8),
                        const Text('🔥', style: TextStyle(fontSize: 15)),
                      ],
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

class _TimerOption extends StatelessWidget {
  const _TimerOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.kenteGold.withValues(alpha: 0.15)
              : AppColors.elevated,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.kenteGold : Colors.transparent,
            width: 2,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTheme.display(
            14,
            FontWeight.w800,
            color: selected ? AppColors.kenteGold : AppColors.slate300,
          ),
        ),
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.adinkraEmerald.withValues(alpha: 0.15)
              : AppColors.elevated,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.adinkraEmerald : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 5),
            Text(title, style: AppTheme.display(12, FontWeight.w700)),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: AppTheme.body(
                10,
                FontWeight.w500,
                color: AppColors.slate400,
              ),
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }
}
