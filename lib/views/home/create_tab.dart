import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_theme.dart';
import '../../../core/max_width.dart';
import '../../../core/tactile_button.dart';
import '../game/setup_sheet.dart';
import '../../state/game_provider.dart';
import '../../state/party_provider.dart';

class CreateTab extends StatefulWidget {
  const CreateTab({super.key});

  @override
  State<CreateTab> createState() => _CreateTabState();
}

class _CreateTabState extends State<CreateTab> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _promptController = TextEditingController();
  final ScrollController _listScrollController = ScrollController();

  static const List<({String chip, String prompt})> _ideas = [
    (chip: '+ Hot Banku & Okro', prompt: 'Eating hot Banku with Okro'),
    (chip: '+ Bolt cancelling', prompt: 'Bolt driver cancelling at arrival'),
    (chip: '+ Dancing at Osu', prompt: 'Dancing Kupe at Osu'),
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _promptController.dispose();
    _listScrollController.dispose();
    super.dispose();
  }

  void _addPrompt() {
    if (context.read<PartyProvider>().addCustomPrompt(_promptController.text)) {
      _promptController.clear();
    }
  }

  void _saveAndPlay() {
    final party = context.read<PartyProvider>();
    final deckId = party.saveCustomDeck(rawTitle: _titleController.text);
    if (deckId == null) {
      FocusScope.of(context).unfocus();
      return;
    }
    _titleController.clear();
    final deck = party.decks.firstWhere((d) => d.id == deckId);
    context.read<GameProvider>().openSetup(deck);
    showSetupSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    final party = context.watch<PartyProvider>();
    return MaxWidth(
      maxWidth: contentMaxWidth(context),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: [
          Text('Create Deck', style: AppTheme.display(24, FontWeight.w800)),
          const SizedBox(height: 2),
          Text(
            "Add your squad's inside jokes & play immediately!",
            style: AppTheme.body(
              12,
              FontWeight.w500,
              color: AppColors.slate400,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Icon'),
                        const SizedBox(height: 6),
                        TapScaleBox(
                          onTap: party.cycleCustomEmoji,
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.elevated,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.10),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              PartyProvider.customEmojis[party
                                  .customEmojiIndex],
                              style: const TextStyle(fontSize: 24),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Deck Name'),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 48,
                            child: TextField(
                              controller: _titleController,
                              maxLength: 28,
                              style: AppTheme.body(14, FontWeight.w600),
                              decoration: const InputDecoration(
                                counterText: '',
                                hintText: 'e.g., East Legon Vibes',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _label('Prompts (${party.customPrompts.length} added — min 3)'),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: TextField(
                          controller: _promptController,
                          onSubmitted: (_) => _addPrompt(),
                          style: AppTheme.body(14, FontWeight.w500),
                          decoration: const InputDecoration(
                            hintText: 'Type a hilarious action...',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TactileButton(
                      variant: TactileVariant.emerald,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      borderRadius: 14,
                      onPressed: _addPrompt,
                      child: Text(
                        'Add',
                        style: AppTheme.display(14, FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'QUICK ADD IDEAS:',
                  style: AppTheme.body(
                    10,
                    FontWeight.w700,
                    color: AppColors.slate400,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final idea in _ideas)
                      TapScaleBox(
                        onTap: () => party.quickAddPrompt(idea.prompt),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.elevated,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.05),
                            ),
                          ),
                          child: Text(
                            idea.chip,
                            style: AppTheme.body(
                              11,
                              FontWeight.w500,
                              color: AppColors.slate300,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _PromptsList(
                  controller: _listScrollController,
                  prompts: party.customPrompts,
                ),
                const SizedBox(height: 16),
                TactileButton(
                  expand: true,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  borderRadius: 18,
                  onPressed: _saveAndPlay,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Save & Play Deck',
                        style: AppTheme.display(14, FontWeight.w800),
                      ),
                      const SizedBox(width: 8),
                      const Text('🚀', style: TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _label(String text) => Text(
    text,
    style: AppTheme.body(11, FontWeight.w700, color: AppColors.slate400),
  );
}

class _PromptsList extends StatelessWidget {
  const _PromptsList({required this.controller, required this.prompts});

  final ScrollController controller;
  final List<String> prompts;

  @override
  Widget build(BuildContext context) {
    if (prompts.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        child: Text(
          'No prompts yet. Add at least 3 to save & play!',
          style: AppTheme.body(12, FontWeight.w500, color: AppColors.slate500),
          textAlign: TextAlign.center,
        ),
      );
    }
    return SizedBox(
      height: 144,
      child: ListView.builder(
        controller: controller,
        padding: EdgeInsets.zero,
        itemCount: prompts.length,
        itemBuilder: (context, index) => Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: AppColors.elevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${index + 1}. ${prompts[index]}',
                  style: AppTheme.body(12, FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              GestureDetector(
                onTap: () =>
                    context.read<PartyProvider>().removeCustomPrompt(index),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    '✕',
                    style: AppTheme.body(
                      12,
                      FontWeight.w800,
                      color: AppColors.coralRed,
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
