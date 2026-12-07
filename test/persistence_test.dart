import 'package:chale_act/services/haptics_service.dart';
import 'package:chale_act/services/sound_service.dart';
import 'package:chale_act/services/storage_service.dart';
import 'package:chale_act/state/party_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<PartyProvider> buildParty(StorageService storage) async => PartyProvider(
  SoundService()..enabled = false,
  HapticsService(),
  storage: storage,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = await StorageService.load();
  });

  test('settings and teams survive a restart', () async {
    final first = await buildParty(storage);
    first.toggleSound();
    first.toggleHaptics();
    first.toggleHaptics(); // back on
    first.updateTeamName(0, 'Team Shito');
    first.adjustTeamScore(0, 12);
    first.adjustTeamScore(1, 5);
    first.rotateActiveTeam();

    final restored = await buildParty(storage);
    expect(restored.soundEnabled, isFalse);
    expect(restored.hapticsEnabled, isTrue);
    expect(restored.teams[0].name, 'Team Shito');
    expect(restored.teams[0].score, 12);
    expect(restored.teams[1].score, 5);
    expect(restored.activeTeamIndex, 1);
  });

  test('custom decks survive a restart', () async {
    final first = await buildParty(storage);
    first.customPrompts.addAll([
      'Dance azonto',
      'Hawk gari photo',
      'Argue trotro fare',
    ]);
    final id = first.saveCustomDeck(rawTitle: 'Squad Night');
    expect(id, isNotNull);

    final restored = await buildParty(storage);
    final deck = restored.decks.firstWhere((d) => d.title == 'Squad Night');
    expect(deck.category, 'Custom');
    expect(deck.prompts, hasLength(3));
  });

  test('corrupt storage entries are skipped, not fatal', () async {
    SharedPreferences.setMockInitialValues({
      'custom_decks': ['not json', '{"id":"x","title":"Bad"}'],
    });
    final broken = await StorageService.load();
    expect(broken.customDecks, isEmpty);

    final party = await buildParty(broken);
    expect(party.decks.length, greaterThan(0));
  });

  test('fresh install keeps sane defaults', () async {
    final party = await buildParty(storage);
    expect(party.soundEnabled, isTrue);
    expect(party.hapticsEnabled, isTrue);
    expect(party.teamMode, isFalse);
    expect(party.teams[0].name, 'Team Jollof');
    expect(party.teams[0].score, 0);
  });
}
