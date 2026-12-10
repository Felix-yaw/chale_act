# Chale Act! — Ghanaian Charades 🇬🇭

A fully offline, dark-mode party game of charades built with Flutter. One player
holds the phone on their forehead, prompts from Ghanaian street life flash on
screen, and the rest of the party acts them out. Answers are given with a
**wrist tilt** — no buttons needed (buttons work too).

No accounts. No network. No ads. Everything lives on the device.

## The idea

The actor rests the phone on their forehead. The app deals prompt cards and runs
a round timer. When the actor guesses what the party is acting out, they tilt
their head **down (a nod) = "GOT IT!"** (+1). To skip a card, they tip their head
**up = "PASS"**. The detector calibrates to whatever angle the phone happens to
be at, so it works at any forehead tilt — and you can tap the calibration chip
mid-round to recalibrate.

## Features

- **Tilt-to-answer engine** — the hold pose is the average of the first few
  sensor samples (a shaky moment can't skew calibration), gestures fire at a
  forehead-friendly ~20° pitch, drift is handled by auto re-arming, and a
  **Reverse tilt** switch flips the mapping for anyone who prefers it
  (see `lib/services/tilt_gesture_detector.dart`)
- **6 hand-written Ghanaian decks** — Trotro & Traffic, Chop Bar & Street Food,
  Ghanaian Parents, Wedding & Party, Daily Accra Hustle, Culture & Nostalgia —
  each with difficulty badge and prompt list, plus your own custom decks
- **Create tab** — write your own prompts or full custom decks; they persist
  across restarts
- **Team mode** — two named teams with persistent scores; the app tracks whose
  turn it is and rotates after each round
- **Two play modes** — 📱 *Forehead Tilt* (phone on the forehead, tilt to
  answer) or 🎭 *Act It Out* (you read the card and mime for your squad)
- **Round timer** — pick 30 / 60 / 90 s (default 60); last 10 seconds turn
  urgent with sound and haptics
- **Results screen** — per-card recap with the ability to fix a wrong call
  (flip a pass to a score and back), confetti, and team scoreboards
- **Party polish** — Kente-inspired dark theme, countdown hype numbers,
  procedural sound effects, haptics, screen kept awake during play
  (`wakelock_plus`), and layouts that handle portrait and landscape (including
  display cutouts)

## How to use

### Play tab (home)

1. Tap a deck card — or hit the **⚡ Quick Party Play** hero for an instant
   shuffle of every Ghanaian everyday prompt.
2. In the setup sheet pick the **Round Timer** (30 / 60 / 90 s), who is
   playing, and the **Play Style** (Forehead Tilt or Act It Out), then start.
3. A hype countdown runs (the layout works in portrait or landscape). In tilt
   mode, rest the phone on your forehead and keep still ~1 s until the chip
   reads *"Tilt live"* — tap it any time to recalibrate.
4. **Tip up = GOT IT (+1). Nod down = PASS.** Prefer it the other way? Flip
   **Reverse tilt controls** in the setup sheet. The on-screen Pass / Got it
   buttons do the same thing for one-handed play.
5. The round ends when the timer hits zero; the results screen lists every
   card. Tap a card to flip its result if the party disagrees with the call.

### Teams tab

- Toggle **Team mode** on, rename both teams, and pick their emojis.
- The setup sheet shows who is up (*"…'s Turn"*) and lets you **Switch** teams
  mid-setup; round scores post to the active team and survive app restarts.
  Use **Reset scores** to start a new party.

### Create tab

- Type a prompt and quick-add it (the tab also offers one-tap suggestion chips
  like *"+ Hot Banku & Okro"*), or **save your pile as a new named deck**.
- Custom prompts and decks appear in the deck picker on the Play tab, and can
  be removed again any time.

The 🔊 (sound) and 📳 (vibration) toggles in the home header switch effects on
and off for the whole party.

## Getting started

```bash
flutter pub get
flutter run
```

Requires a Flutter SDK with Dart `^3.11.5`. The tilt engine, sound, haptics and
wake-lock need a physical Android/iOS device; on desktop/web the app still runs
and the Pass/Got it buttons work (motion services no-op gracefully).

### Tests and analysis

```bash
flutter analyze
flutter test
```

The suite covers app boot, full game flow, tilt gesture recognition, persistence
across restarts, and portrait/landscape behavior.

## Project structure

```
lib/
├── core/            # theme, Kente palette, shared UI atoms (tactile button,
│                    #  pulse dot, max-width shell)
├── data/            # the six built-in Ghanaian decks
├── models/          # Deck, Team / RoundResult models
├── services/        # tilt, haptics, sound, SharedPreferences storage
├── state/           # GameProvider (phase, timer, scoring),
│                    #  PartyProvider (teams, decks, settings)
└── views/
    ├── home/        # Play / Teams / Create tabs + shell
    └── game/        # countdown, game screen, results, setup sheet, confetti
```

## Design system

- **Palette** — night `#0F111A` background, Kente gold `#F5B700`, palm green
  `#00C896`, purple `#6C5CE7`, danger `#FF4D5A` (`lib/core/app_colors.dart`,
  `lib/core/kente.dart`)
- **Type** — Outfit for display, Plus Jakarta Sans for body (self-hosted in
  `assets/fonts/`)

## Privacy

Chale Act! never touches the network. Team names, scores, sound/haptics
preferences, custom prompts and custom decks are stored locally via
`shared_preferences` and never leave the phone.
