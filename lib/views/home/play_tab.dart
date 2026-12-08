import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_theme.dart';
import '../../../core/kente.dart';
import '../../../core/max_width.dart';
import '../../../core/tactile_button.dart';
import '../../../models/deck.dart';
import '../../../state/party_provider.dart';
import '../game/setup_sheet.dart';

class PlayTab extends StatelessWidget {
  const PlayTab({super.key});

  @override
  Widget build(BuildContext context) {
    final party = context.watch<PartyProvider>();
    final decks = party.filteredDecks;
    return MaxWidth(
      maxWidth: contentMaxWidth(context),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: [
          if (party.teamMode) const _HomeTeamBanner(),
          const _HeroCard(),
          const SizedBox(height: 20),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final category in party.visibleCategories) ...[
                  _CategoryChip(
                    label: category,
                    active: party.activeCategory == category,
                    onTap: () => party.selectCategory(category),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Choose Your Vibe',
                style: AppTheme.display(16, FontWeight.w800),
              ),
              Text(
                '${decks.length} Deck${decks.length == 1 ? '' : 's'}',
                style: AppTheme.body(
                  12,
                  FontWeight.w600,
                  color: AppColors.slate400,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _DeckGrid(decks: decks),
        ],
      ),
    );
  }
}

class _HomeTeamBanner extends StatelessWidget {
  const _HomeTeamBanner();

  @override
  Widget build(BuildContext context) {
    final party = context.watch<PartyProvider>();
    final team = party.activeTeam;
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: [
            AppColors.electricIndigo.withValues(alpha: 0.25),
            AppColors.adinkraEmerald.withValues(alpha: 0.20),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.electricIndigo.withValues(alpha: 0.30),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Text('⚔️', style: TextStyle(fontSize: 14)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TEAM MODE ACTIVE',
                  style: AppTheme.body(
                    10,
                    FontWeight.w700,
                    color: AppColors.slate300,
                  ),
                ),
                Text(
                  '${team.emoji} ${team.name}\'s Turn (${team.score} pts)',
                  style: AppTheme.display(14, FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => party.switchTab(1),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.kenteGold.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                'Scores',
                style: AppTheme.body(
                  12,
                  FontWeight.w700,
                  color: AppColors.kenteGold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: KentePatternOverlay(
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.electricIndigo,
                AppColors.heroMid,
                AppColors.heroDeep,
              ],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: AppColors.electricIndigo.withValues(alpha: 0.20),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const KenteStrip(height: 6),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.30),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: AppColors.kenteGold.withValues(
                                      alpha: 0.30,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  '⚡ QUICK PARTY PLAY',
                                  style: AppTheme.body(
                                    10,
                                    FontWeight.w700,
                                    color: AppColors.kenteGold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Accra Rush Hour Mix',
                                style: AppTheme.display(24, FontWeight.w900),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Instant shuffle of the funniest Ghanaian everyday vibes. Hold up & act!',
                                style: AppTheme.body(
                                  12,
                                  FontWeight.w500,
                                  color: AppColors.indigo100.withValues(
                                    alpha: 0.90,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Transform.rotate(
                          angle: 0.052,
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.20),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              '🚌',
                              style: TextStyle(fontSize: 34),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            '🃏 60+ Cards   •   🔥 Crowd Fav',
                            style: AppTheme.body(
                              11,
                              FontWeight.w600,
                              color: AppColors.indigo100.withValues(
                                alpha: 0.80,
                              ),
                            ),
                          ),
                        ),
                        TactileButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 11,
                          ),
                          borderRadius: 18,
                          onPressed: () => openDeckSetup(
                            context,
                            context.read<PartyProvider>().quickMixDeck(),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Play Now',
                                style: AppTheme.display(14, FontWeight.w800),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '▶',
                                style: AppTheme.display(11, FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.kenteGold : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: active
              ? null
              : Border.all(color: Colors.white.withValues(alpha: 0.10)),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: AppColors.kenteGold.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: AppTheme.body(
            12,
            FontWeight.w700,
            color: active ? AppColors.obsidian : AppColors.slate300,
          ),
        ),
      ),
    );
  }
}

class _DeckGrid extends StatelessWidget {
  const _DeckGrid({required this.decks});

  final List<Deck> decks;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Two cards across on a portrait phone, three in landscape, four on
        // a tablet — tiles stay at a readable card size either way.
        final columns = (constraints.maxWidth / 230).round().clamp(2, 4);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: columns >= 3 ? 1.05 : 0.95,
          ),
          itemCount: decks.length,
          itemBuilder: (context, index) => _DeckCard(deck: decks[index]),
        );
      },
    );
  }
}

class _DeckCard extends StatefulWidget {
  const _DeckCard({required this.deck});

  final Deck deck;

  @override
  State<_DeckCard> createState() => _DeckCardState();
}

class _DeckCardState extends State<_DeckCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final deck = widget.deck;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: () => openDeckSetup(context, deck),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutBack,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            color: AppColors.surface,
            border: Border.all(color: deck.borderColor),
            boxShadow: const [
              BoxShadow(
                color: Colors.black38,
                blurRadius: 14,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(25),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [deck.gradientTop, deck.gradientBottom],
                ),
              ),
              child: _CardBody(deck: deck),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardBody extends StatelessWidget {
  const _CardBody({required this.deck});

  final Deck deck;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(deck.emoji, style: const TextStyle(fontSize: 24)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: deck.badgeBackground,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  deck.difficulty.toUpperCase(),
                  style: AppTheme.body(
                    10,
                    FontWeight.w800,
                    color: deck.badgeForeground,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                deck.title,
                style: AppTheme.display(15, FontWeight.w800),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '🃏 ${deck.prompts.length} cards',
                    style: AppTheme.body(
                      11,
                      FontWeight.w600,
                      color: AppColors.slate300.withValues(alpha: 0.80),
                    ),
                  ),
                  Text(
                    '→',
                    style: AppTheme.body(
                      12,
                      FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.60),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
