# Świąteczna Przygoda Implementation Plan

**Goal:** Android puzzle game for ages 2-4 with 10 Christmas levels, delivered as an APK.

**Architecture:** One `FlameGame` with a 1600x900 logical area that always fits the screen. It shows either the map or one `Level`. Levels are built from shared pieces: `Pic` (drawn in code), `Item` (draggable), `Spot` (drop target), `TapPic`. Every level exposes `nextHint()`, which drives both the hint hand and the automated playthrough tests.

**Tech Stack:** Flutter 3.50, Flame 1.38, audioplayers 6.8, shared_preferences.

**Spec:** `docs/superpowers/specs/2026-12-23-swiateczna-przygoda-design.md`

## Global Constraints
- Landscape, fullscreen, screen stays on, offline.
- Touch targets at least 140 logical units (about 2 cm on an 11" tablet).
- No losing, timer, points or required reading.
- All art and sound are generated in this repo.

## Review Focus
- Palm resting on the screen during a drag: the drag continues.
- Second finger on an item already being dragged: ignored.
- Rapid taps on memory cards: never more than two open, pairs stay solvable.
- Short tap on the home button: stays in the level.
- Drop outside any target: the item returns and can be dragged again.

## Tasks
- [x] **1. Foundation:** `lib/main.dart`, `lib/game.dart` (map, home button, progress), `lib/pieces.dart` (Pic, Item, Spot, TapPic, Hand, Snow, Confetti), `lib/art.dart`, `lib/sound.dart`, Android manifest and activity.
- [x] **2. Levels 1-10:** `lib/levels.dart`; `Level.nextHint()` returns the next correct move.
- [x] **3. Tests:** `test/game_test.dart` plays all 10 levels with real gestures by following `nextHint()`, plus one test per Review Focus line and a target-size check.
- [x] **4. Sounds and icon:** `tool/make_sounds.py`, icon rendered from the game's own art.
- [x] **5. Verify:** `flutter analyze`, `flutter test`, release APK, run on the tablet and phone emulators, look at every level.
