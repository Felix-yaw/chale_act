import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/kente.dart';
import '../../core/max_width.dart';
import '../../core/tactile_button.dart';
import '../../models/party.dart';
import '../../state/game_provider.dart';
import '../../state/party_provider.dart';
import 'confetti.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final party = context.watch<PartyProvider>();
    final score = game.roundScore;
    final total = game.roundResults.length;
    final rank = game.rank;
    final team = party.activeTeam;
    final compact = MediaQuery.sizeOf(context).height < 520;
    return Positioned.fill(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) game.returnToDecks();
        },
        child: ColoredBox(
          color: AppColors.obsidian,
          child: Stack(
            children: [
              if (score > 0) const Positioned.fill(child: ConfettiBurst()),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: CenteredWidth(
                    maxWidth: contentMaxWidth(context),
                    child: Column(
                      children: [
                        _ScoreHero(
                          compact: compact,
                          rankLabel: rank.label,
                          accent: rank.accent,
                          badgeBackground: rank.badgeBackground,
                          border: rank.border,
                          score: score,
                          teamBanner: game.roundTeamAwarded && party.teamMode
                              ? '+$score pts added to ${team.emoji} ${team.name} '
                                    '(Total: ${team.score})'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                'Round Recap',
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: AppTheme.display(
                                  14,
                                  FontWeight.w700,
                                  color: AppColors.slate300,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                '$score Got It • ${total - score} Passed',
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: AppTheme.body(
                                  12,
                                  FontWeight.w600,
                                  color: AppColors.slate400,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: total == 0
                              ? Center(
                                  child: Text(
                                    'No cards completed this round. Tap Play Again!',
                                    style: AppTheme.body(
                                      12,
                                      FontWeight.w500,
                                      color: AppColors.slate500,
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  itemCount: game.roundResults.length,
                                  itemBuilder: (context, index) {
                                    final result = game.roundResults[index];
                                    final correct =
                                        result.status == CardStatus.correct;
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: TapScaleBox(
                                        onTap: () =>
                                            game.toggleResultItem(index),
                                        child: Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.all(14),
                                          decoration: BoxDecoration(
                                            color: AppColors.surface,
                                            borderRadius: BorderRadius.circular(
                                              18,
                                            ),
                                            border: Border.all(
                                              color: correct
                                                  ? AppColors.adinkraEmerald
                                                        .withValues(alpha: 0.35)
                                                  : AppColors.coralRed
                                                        .withValues(
                                                          alpha: 0.30,
                                                        ),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  result.text,
                                                  style: AppTheme.body(
                                                    12,
                                                    FontWeight.w600,
                                                    color: correct
                                                        ? Colors.white
                                                        : AppColors.slate400,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: correct
                                                      ? AppColors.adinkraEmerald
                                                            .withValues(
                                                              alpha: 0.20,
                                                            )
                                                      : AppColors.coralRed
                                                            .withValues(
                                                              alpha: 0.20,
                                                            ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                ),
                                                child: Text(
                                                  correct
                                                      ? '✓ GOT IT'
                                                      : '✕ PASS',
                                                  style: AppTheme.body(
                                                    10,
                                                    FontWeight.w800,
                                                    color: correct
                                                        ? AppColors
                                                              .adinkraEmerald
                                                        : AppColors.coralRed,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                        Container(
                          padding: const EdgeInsets.only(top: 12),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: Colors.white.withValues(alpha: 0.10),
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: TactileButton(
                                  variant: TactileVariant.surface,
                                  expand: true,
                                  borderRadius: 18,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                  onPressed: game.returnToDecks,
                                  child: Center(
                                    child: Text(
                                      'Back to Decks',
                                      style: AppTheme.display(
                                        14,
                                        FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TactileButton(
                                  expand: true,
                                  borderRadius: 18,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                  onPressed: game.playAgain,
                                  child: Center(
                                    child: Text(
                                      party.teamMode
                                          ? 'Next Team →'
                                          : 'Play Again 🔥',
                                      style: AppTheme.display(
                                        14,
                                        FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScoreHero extends StatelessWidget {
  const _ScoreHero({
    this.compact = false,
    required this.rankLabel,
    required this.accent,
    required this.badgeBackground,
    required this.border,
    required this.score,
    required this.teamBanner,
  });

  final bool compact;
  final String rankLabel;
  final Color accent;
  final Color badgeBackground;
  final Color border;
  final int score;
  final String? teamBanner;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surface, AppColors.elevated],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Column(
          children: [
            const KenteStrip(height: 6),
            Padding(
              padding: compact
                  ? const EdgeInsets.fromLTRB(16, 8, 16, 10)
                  : const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBackground,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: border),
                    ),
                    child: Text(
                      rankLabel,
                      style: AppTheme.display(
                        12,
                        FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 2 : 8),
                  TweenAnimationBuilder<double>(
                    key: ValueKey(score),
                    tween: Tween(begin: 0, end: score.toDouble()),
                    duration: Duration(
                      milliseconds: score > 0
                          ? (40 * score).clamp(450, 8000)
                          : 200,
                    ),
                    builder: (context, value, _) => Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${value.round()}',
                          style: AppTheme.display(
                            compact ? 36 : 58,
                            FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'pts',
                          style: AppTheme.display(
                            18,
                            FontWeight.w700,
                            color: AppColors.slate400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap any card below to resolve party disputes!',
                    style: AppTheme.body(
                      12,
                      FontWeight.w500,
                      color: AppColors.slate300,
                    ),
                  ),
                  if (teamBanner != null) ...[
                    SizedBox(height: compact ? 6 : 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.electricIndigo.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.electricIndigo.withValues(
                            alpha: 0.40,
                          ),
                        ),
                      ),
                      child: Text(
                        teamBanner!,
                        textAlign: TextAlign.center,
                        style: AppTheme.body(
                          12,
                          FontWeight.w700,
                          color: AppColors.indigo200,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
