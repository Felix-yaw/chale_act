import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/app_colors.dart';
import 'core/app_theme.dart';
import 'services/haptics_service.dart';
import 'services/sound_service.dart';
import 'services/storage_service.dart';
import 'state/game_provider.dart';
import 'state/party_provider.dart';
import 'views/game/countdown_screen.dart';
import 'views/game/game_screen.dart';
import 'views/game/results_screen.dart';
import 'views/home/home_shell.dart';
import 'views/intro/intro_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Orientation is never forced anywhere in the app (the stable Charades
  // approach): every screen adapts to the way the party holds the phone,
  // and programmatic orientation flips no longer churn the engine mid-round.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  // Party settings and custom decks survive restarts; a storage failure
  // must never prevent the game from starting.
  StorageService? storage;
  try {
    storage = await StorageService.load();
  } catch (_) {
    storage = null;
  }
  runApp(ChaleActApp(storage: storage));
}

class ChaleActApp extends StatefulWidget {
  const ChaleActApp({super.key, this.storage, this.showIntro = true});

  final StorageService? storage;

  /// Cold-start brand intro. Tests that drive the home shell directly set
  /// this to false; real launches always get the kente animation.
  final bool showIntro;

  @override
  State<ChaleActApp> createState() => _ChaleActAppState();
}

class _ChaleActAppState extends State<ChaleActApp> {
  final SoundService _sound = SoundService();
  late final HapticsService _haptics = HapticsService();
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    // Backgrounding only STOPS playback; the pre-loaded SoundPool players
    // stay resident (dispose/load races are a native crash source). Android
    // also fires onInactive while the device ROTATES, so releasing there
    // churned the platform thread mid-round — pause stays on onPause only.
    _lifecycleListener = AppLifecycleListener(
      onPause: _sound.releasePlayer,
      onDetach: _sound.releasePlayer,
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _sound.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) =>
              PartyProvider(_sound, _haptics, storage: widget.storage),
        ),
        ListenableProvider<ToastController>(
          create: (ctx) => ctx.read<PartyProvider>().toast,
          dispose: (_, _) {},
        ),
        ChangeNotifierProxyProvider<PartyProvider, GameProvider>(
          create: (ctx) => GameProvider(ctx.read<PartyProvider>(), _sound),
          update: (_, party, game) => game ?? GameProvider(party, _sound),
        ),
      ],
      child: MaterialApp(
        title: 'Chale Act!',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        // Party screens are dense: allow modest font scaling, but clamp the
        // extremes so accessibility settings can't break the game layout.
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final scale = mq.textScaler.scale(14) / 14;
          return MediaQuery(
            data: mq.copyWith(
              textScaler: TextScaler.linear(scale.clamp(0.85, 1.35)),
            ),
            child: child!,
          );
        },
        home: _BootShell(showIntro: widget.showIntro),
      ),
    );
  }
}

class _BootShell extends StatefulWidget {
  const _BootShell({required this.showIntro});

  final bool showIntro;

  @override
  State<_BootShell> createState() => _BootShellState();
}

class _BootShellState extends State<_BootShell> {
  late bool _showIntro = widget.showIntro;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const _GameOverlayShell(),
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 340),
            switchOutCurve: Curves.easeIn,
            child: _showIntro
                ? IntroScreen(
                    key: IntroScreen.screenKey,
                    onDone: () => setState(() => _showIntro = false),
                  )
                : const SizedBox.shrink(key: ValueKey<String>('intro-done')),
          ),
        ),
      ],
    );
  }
}

class _GameOverlayShell extends StatelessWidget {
  const _GameOverlayShell();

  @override
  Widget build(BuildContext context) {
    final phase = context.select<GameProvider, GamePhase>((g) => g.phase);
    return PopScope(
      canPop: phase == GamePhase.none,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final game = context.read<GameProvider>();
        switch (phase) {
          case GamePhase.countdown:
          case GamePhase.playing:
            game.abortGame();
          case GamePhase.results:
            game.returnToDecks();
          case GamePhase.setup:
          case GamePhase.none:
            break;
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.obsidian,
        body: Stack(
          children: [
            const HomeShell(),
            if (phase == GamePhase.countdown) const CountdownScreen(),
            if (phase == GamePhase.playing) const GameScreen(),
            if (phase == GamePhase.results) const ResultsScreen(),
          ],
        ),
      ),
    );
  }
}
