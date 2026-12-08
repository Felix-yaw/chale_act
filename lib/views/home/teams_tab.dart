import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_theme.dart';
import '../../../core/max_width.dart';
import '../../../core/pulse_dot.dart';
import '../../../core/tactile_button.dart';
import '../../state/party_provider.dart';

class TeamsTab extends StatefulWidget {
  const TeamsTab({super.key});

  @override
  State<TeamsTab> createState() => _TeamsTabState();
}

class _TeamsTabState extends State<TeamsTab> {
  late final List<TextEditingController> _nameControllers;

  @override
  void initState() {
    super.initState();
    final party = context.read<PartyProvider>();
    _nameControllers = [
      TextEditingController(text: party.teams[0].name),
      TextEditingController(text: party.teams[1].name),
    ];
  }

  @override
  void dispose() {
    for (final controller in _nameControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final party = context.watch<PartyProvider>();
    return MaxWidth(
      maxWidth: contentMaxWidth(context),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Party Teams',
                      style: AppTheme.display(24, FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Track scores across rounds & settle debates!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        12,
                        FontWeight.w500,
                        color: AppColors.slate400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _TeamModeToggle(
                active: party.teamMode,
                onTap: party.toggleTeamMode,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _TeamCard(
                  index: 0,
                  accent: AppColors.kenteGold,
                  controller: _nameControllers[0],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TeamCard(
                  index: 1,
                  accent: AppColors.adinkraEmerald,
                  controller: _nameControllers[1],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    text: '💡 ',
                    style: AppTheme.body(
                      12,
                      FontWeight.w500,
                      color: AppColors.slate300,
                    ),
                    children: const [
                      TextSpan(
                        text: 'Tip: ',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      TextSpan(
                        text:
                            'Tap a team card to select who is acting next. When ',
                        style: TextStyle(color: AppColors.slate300),
                      ),
                      TextSpan(
                        text: 'Team Mode',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      TextSpan(
                        text:
                            ' is On, points earned at the end of every round automatically add to the active team!',
                        style: TextStyle(color: AppColors.slate300),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TactileButton(
                        variant: TactileVariant.emerald,
                        expand: true,
                        onPressed: party.startTeamPlay,
                        child: Center(
                          child: Text(
                            'Pick Deck & Play',
                            style: AppTheme.display(14, FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    TactileButton(
                      variant: TactileVariant.surface,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      onPressed: party.resetTeamScores,
                      child: Text(
                        'Reset',
                        style: AppTheme.display(
                          12,
                          FontWeight.w700,
                          color: AppColors.slate300,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamModeToggle extends StatelessWidget {
  const _TeamModeToggle({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: active
              ? AppColors.adinkraEmerald.withValues(alpha: 0.15)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active
                ? AppColors.adinkraEmerald.withValues(alpha: 0.50)
                : Colors.white.withValues(alpha: 0.10),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PulseDot(
              color: active ? AppColors.adinkraEmerald : AppColors.slate500,
            ),
            const SizedBox(width: 6),
            Text(
              active ? 'Active' : 'Off',
              style: AppTheme.body(
                12,
                FontWeight.w700,
                color: active ? AppColors.adinkraEmerald : AppColors.slate400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamCard extends StatelessWidget {
  const _TeamCard({
    required this.index,
    required this.accent,
    required this.controller,
  });

  final int index;
  final Color accent;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final party = context.watch<PartyProvider>();
    final team = party.teams[index];
    final isTurn = party.activeTeamIndex == index;
    return GestureDetector(
      onTap: () => party.setActiveTeam(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: isTurn ? accent : Colors.white.withValues(alpha: 0.10),
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(team.emoji, style: const TextStyle(fontSize: 22)),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: isTurn ? 1 : 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'UP NEXT',
                      style: AppTheme.body(
                        9,
                        FontWeight.w800,
                        color: AppColors.obsidian,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              onChanged: (value) => party.updateTeamName(index, value),
              onTap: () {},
              style: AppTheme.display(16, FontWeight.w800),
              maxLength: 20,
              maxLines: 1,
              decoration: const InputDecoration(
                counterText: '',
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 6,
                ),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide.none,
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${team.score}',
                  style: AppTheme.display(36, FontWeight.w900, color: accent),
                ),
                const SizedBox(width: 4),
                Text(
                  'pts',
                  style: AppTheme.body(
                    12,
                    FontWeight.w600,
                    color: AppColors.slate400,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _ScoreButton(
                    label: '-1',
                    background: AppColors.elevated,
                    foreground: AppColors.slate300,
                    onTap: () => party.adjustTeamScore(index, -1),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _ScoreButton(
                    label: '+1',
                    background: accent.withValues(alpha: 0.20),
                    foreground: accent,
                    onTap: () => party.adjustTeamScore(index, 1),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreButton extends StatelessWidget {
  const _ScoreButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapScaleBox(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTheme.body(12, FontWeight.w700, color: foreground),
        ),
      ),
    );
  }
}
