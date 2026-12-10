import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/default_decks.dart';
import '../models/deck.dart';

/// Lightweight persistence for everything the party configures: toggles,
/// team names/scores and custom decks. All writes are fire-and-forget; the
/// game never blocks on disk.
class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static const _kSound = 'sound_enabled';
  static const _kHaptics = 'haptics_enabled';
  static const _kReverseTilt = 'reverse_tilt';
  static const _kTeamMode = 'team_mode';
  static const _kTeamNames = 'team_names';
  static const _kTeamScores = 'team_scores';
  static const _kActiveTeam = 'active_team_index';
  static const _kCustomDecks = 'custom_decks';

  static Future<StorageService> load() async =>
      StorageService(await SharedPreferences.getInstance());

  bool get soundEnabled => _prefs.getBool(_kSound) ?? true;
  void setSoundEnabled(bool value) => _done(_prefs.setBool(_kSound, value));

  bool get hapticsEnabled => _prefs.getBool(_kHaptics) ?? true;
  void setHapticsEnabled(bool value) => _done(_prefs.setBool(_kHaptics, value));

  bool get reverseTilt => _prefs.getBool(_kReverseTilt) ?? false;
  void setReverseTilt(bool value) =>
      _done(_prefs.setBool(_kReverseTilt, value));

  bool get teamMode => _prefs.getBool(_kTeamMode) ?? false;
  void setTeamMode(bool value) => _done(_prefs.setBool(_kTeamMode, value));

  List<String> get teamNames => _prefs.getStringList(_kTeamNames) ?? const [];
  void setTeamNames(List<String> names) =>
      _done(_prefs.setStringList(_kTeamNames, names));

  List<String> get teamScoresRaw =>
      _prefs.getStringList(_kTeamScores) ?? const [];
  int teamScore(int index) => index < teamScoresRaw.length
      ? (int.tryParse(teamScoresRaw[index]) ?? 0)
      : 0;
  void setTeamScores(List<int> scores) => _done(
    _prefs.setStringList(_kTeamScores, [for (final s in scores) '$s']),
  );

  int get activeTeamIndex => (_prefs.getInt(_kActiveTeam) ?? 0).clamp(0, 1);
  void setActiveTeamIndex(int value) =>
      _done(_prefs.setInt(_kActiveTeam, value));

  List<Deck> get customDecks {
    final raw = _prefs.getStringList(_kCustomDecks) ?? const [];
    final decks = <Deck>[];
    for (final entry in raw) {
      try {
        final map = jsonDecode(entry) as Map<String, dynamic>;
        final prompts = (map['prompts'] as List).cast<String>();
        if (prompts.isEmpty) continue;
        decks.add(
          customDeckTemplate(
            id: map['id'] as String,
            title: map['title'] as String,
            emoji: map['emoji'] as String,
            prompts: prompts,
          ),
        );
      } catch (_) {
        // Corrupt entries are skipped rather than crash-booting the app.
      }
    }
    return decks;
  }

  void setCustomDecks(List<Deck> decks) {
    _done(_prefs.setStringList(_kCustomDecks, [
      for (final deck in decks)
        jsonEncode({
          'id': deck.id,
          'title': deck.title,
          'emoji': deck.emoji,
          'prompts': deck.prompts,
        }),
    ]));
  }

  // Fire-and-forget writes: a failed platform write must never surface as
  // an unhandled Future error, which would crash the app over lost prefs.
  void _done(Future<Object?> write) {
    write.then((_) {}, onError: (Object _) {});
  }
}
