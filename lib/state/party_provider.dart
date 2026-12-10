import 'package:flutter/material.dart';

import '../data/default_decks.dart';
import '../models/deck.dart';
import '../models/party.dart';
import '../services/haptics_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';

class PartyProvider extends ChangeNotifier {
  PartyProvider(this.sound, this.haptics, {StorageService? storage})
    : _storage = storage {
    if (storage == null) return;
    soundEnabled = storage.soundEnabled;
    sound.enabled = soundEnabled;
    hapticsEnabled = storage.hapticsEnabled;
    haptics.enabled = hapticsEnabled;
    reverseTilt = storage.reverseTilt;
    teamMode = storage.teamMode;
    activeTeamIndex = storage.activeTeamIndex;
    final names = storage.teamNames;
    for (var i = 0; i < teams.length && i < names.length; i++) {
      if (names[i].isNotEmpty) teams[i].name = names[i];
    }
    for (var i = 0; i < teams.length; i++) {
      teams[i].score = storage.teamScore(i);
    }
    decks.insertAll(0, storage.customDecks);
  }

  final SoundService sound;
  final HapticsService haptics;
  final StorageService? _storage;

  final List<Deck> decks = List.of(defaultDecks);
  String activeCategory = 'All';
  bool soundEnabled = true;
  bool hapticsEnabled = true;
  int activeTab = 0;

  bool teamMode = false;

  /// Forehead-tilt control mapping preference (the Charades reverseGestures
  /// rule): false = tilt up is Got It; true = tilt down is Got It.
  bool reverseTilt = false;
  int activeTeamIndex = 0;
  final List<Team> teams = [
    Team(name: 'Team Jollof', emoji: '🍛'),
    Team(name: 'Team Waakye', emoji: '🍃'),
  ];

  int customEmojiIndex = 0;
  static const List<String> customEmojis = [
    '🔥',
    '💃',
    '🥘',
    '🎤',
    '👑',
    '🌴',
    '🥁',
    '😂',
  ];
  final List<String> customPrompts = [];

  final ToastController toast = ToastController();

  void tap() {
    sound.play(GameSound.tap);
    haptics.select();
  }

  void _save() {
    final storage = _storage;
    if (storage == null) return;
    storage.setSoundEnabled(soundEnabled);
    storage.setHapticsEnabled(hapticsEnabled);
    storage.setReverseTilt(reverseTilt);
    storage.setTeamMode(teamMode);
    storage.setTeamNames([for (final t in teams) t.name]);
    storage.setTeamScores([for (final t in teams) t.score]);
    storage.setActiveTeamIndex(activeTeamIndex);
  }

  void selectCategory(String category) {
    tap();
    activeCategory = category;
    notifyListeners();
  }

  List<String> get visibleCategories => categoryOrder
      .where((c) => c != 'Custom' || decks.any((d) => d.category == 'Custom'))
      .toList();

  List<Deck> get filteredDecks => activeCategory == 'All'
      ? decks
      : decks.where((d) => d.category == activeCategory).toList();

  void switchTab(int index) {
    tap();
    activeTab = index;
    notifyListeners();
  }

  void toggleSound() {
    soundEnabled = !soundEnabled;
    sound.enabled = soundEnabled;
    if (soundEnabled) sound.play(GameSound.tap);
    toast.show(soundEnabled ? 'Sound Effects On 🔊' : 'Sound Muted 🔇');
    notifyListeners();
    _save();
  }

  void toggleHaptics() {
    hapticsEnabled = !hapticsEnabled;
    haptics.enabled = hapticsEnabled;
    if (hapticsEnabled) haptics.medium();
    toast.show(hapticsEnabled ? 'Vibration On 📳' : 'Vibration Off 📴');
    notifyListeners();
    _save();
  }

  void setReverseTilt(bool value) {
    if (value == reverseTilt) return;
    reverseTilt = value;
    tap();
    toast.show(
      value ? 'Tilt flipped: Down = Got It 🔃' : 'Tilt: Up = Got It 🔃',
    );
    notifyListeners();
    _save();
  }

  // ---------------------------------------------------------------- teams
  void toggleTeamMode() {
    tap();
    teamMode = !teamMode;
    notifyListeners();
    toast.show(teamMode ? 'Team Mode Enabled ⚔️' : 'Solo / Free Play Mode');
    _save();
  }

  void setActiveTeam(int index) {
    tap();
    activeTeamIndex = index;
    teamMode = true;
    notifyListeners();
    _save();
  }

  void updateTeamName(int index, String value) {
    final cleaned = value.trim();
    teams[index].name = cleaned.isEmpty
        ? (index == 0 ? 'Team Jollof' : 'Team Waakye')
        : cleaned;
    notifyListeners();
    _save();
  }

  void adjustTeamScore(int index, int delta) {
    tap();
    teams[index].score = (teams[index].score + delta).clamp(0, 1 << 30);
    notifyListeners();
    _save();
  }

  void resetTeamScores() {
    tap();
    for (final team in teams) {
      team.score = 0;
    }
    notifyListeners();
    toast.show('Team scores reset to 0');
    _save();
  }

  Team get activeTeam => teams[activeTeamIndex];

  void startTeamPlay() {
    if (!teamMode) teamMode = true;
    switchTab(0);
    toast.show('Pick a deck for ${activeTeam.name}!');
  }

  void rotateActiveTeam() {
    activeTeamIndex = activeTeamIndex == 0 ? 1 : 0;
    notifyListeners();
    _save();
  }

  // -------------------------------------------------------- deck builder
  void cycleCustomEmoji() {
    tap();
    customEmojiIndex = (customEmojiIndex + 1) % customEmojis.length;
    notifyListeners();
  }

  bool addCustomPrompt(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return false;
    tap();
    customPrompts.add(value);
    notifyListeners();
    return true;
  }

  bool quickAddPrompt(String text) {
    if (customPrompts.contains(text)) {
      toast.show('Already added!');
      return false;
    }
    tap();
    customPrompts.add(text);
    notifyListeners();
    return true;
  }

  void removeCustomPrompt(int index) {
    tap();
    customPrompts.removeAt(index);
    notifyListeners();
  }

  String? saveCustomDeck({required String rawTitle}) {
    final title = rawTitle.trim();
    if (title.isEmpty) {
      toast.show('Give your deck a name first! ✍️');
      return null;
    }
    if (customPrompts.length < 3) {
      toast.show('Add at least 3 prompts to play! 🃏');
      return null;
    }
    final deck = customDeckTemplate(
      id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      emoji: customEmojis[customEmojiIndex],
      prompts: customPrompts,
    );
    decks.insert(0, deck);
    customPrompts.clear();
    sound.play(GameSound.correct);
    toast.show('"${deck.title}" created! 🎉');
    notifyListeners();
    final storage = _storage;
    storage?.setCustomDecks(
      decks.where((d) => d.category == 'Custom').toList(),
    );
    _save();
    return deck.id;
  }

  Deck quickMixDeck() {
    final prompts = decks.expand((d) => d.prompts).toList();
    return Deck(
      id: 'quick-mix',
      title: 'Accra Rush Hour Mix',
      emoji: '⚡',
      category: 'Quick',
      difficulty: 'All-Star',
      description: 'Non-stop shuffle of the best Ghanaian situations & vibes.',
      gradientTop: const Color(0x4D6C5CE7),
      gradientBottom: const Color(0x2600C896),
      borderColor: const Color(0x666C5CE7),
      badgeBackground: const Color(0x406C5CE7),
      badgeForeground: const Color(0xFFB4AAFF),
      prompts: List.of(prompts),
    );
  }
}

class ToastController extends ChangeNotifier {
  String message = '';
  int nonce = 0;

  void show(String text) {
    message = text;
    nonce++;
    notifyListeners();
  }
}
