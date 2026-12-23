# Osobne wyciszanie muzyki i dźwięków: plan wdrożenia

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dwa niezależne przełączniki na mapie: melodie w tle i efekty dźwiękowe.

**Architecture:** Flaga `Sound.muted` dzieli się na `musicMuted` i `soundsMuted`. `ChristmasGame` zapisuje je osobno, a `MapScene` rysuje dwa przyciski.

**Tech Stack:** Flutter, Flame, audioplayers, shared_preferences.

**Spec:** `docs/superpowers/specs/2026-12-23-osobne-wyciszanie-design.md`

## Global Constraints

- Grafika rysowana w kodzie, bez nowych plików i zależności.
- Cele dotyku min. `minTouch`.
- Projekt nie jest repozytorium git: bez kroków commit.

## Review Focus

- Aktualizacja z wyciszoną grą: obie flagi włączone (test).
- Po starej wyciszonej grze rodzic włącza tylko muzykę, restart: dźwięki nadal wyciszone (test).
- Muzyka wyłączona, minimalizacja i powrót: nadal cisza (test).
- Dźwięki wyłączone, muzyka włączona: melodie grają dalej (test).
- Przyciski nie nachodzą na ikonki poziomów ani na siebie (test).

---

### Task 1: Rozdzielenie wyciszania

**Files:**
- Modify: `lib/sound.dart`, `lib/game.dart`
- Test: `test/game_test.dart`

**Interfaces:**
- Produces: `static bool Sound.musicMuted`, `static bool Sound.soundsMuted`, `static void Sound.setMusicMuted(bool value)`, `void ChristmasGame.toggleMusic()`, `void ChristmasGame.toggleSounds()`. Znikają `Sound.muted`, `Sound.setMuted`, `toggleMuted`.

- [ ] **Step 1: Zmień testy**

W `setUp` ustaw `Sound.musicMuted = false; Sound.soundsMuted = false;`. W teście pociągu `Sound.muted = true` zastąp `Sound.soundsMuted = true`.

W `music stops when muted or in the background` przycisk nazwij `note` (ta sama pozycja `Vector2(1500, 95)`), asercje bez zmian.

Dodaj:

```dart
testWidgets('music and sounds are muted separately', (tester) async {
  final played = <String>[];
  Sound.onPlay = played.add;
  addTearDown(() => Sound.onPlay = null);
  await start(tester);
  final note = screen(Vector2(1500, 95));
  final speaker = screen(Vector2(1500, 260));

  await tester.tapAt(speaker);
  expect(Sound.soundsMuted, isTrue);
  expect(Sound.musicWanted, isTrue);
  expect(played, isEmpty);

  await tester.tapAt(speaker);
  played.clear();
  await tester.tapAt(note);
  expect(Sound.musicWanted, isFalse);
  expect(Sound.soundsMuted, isFalse);
  expect(played, ['pop']);

  final prefs = await SharedPreferences.getInstance();
  expect(prefs.getBool('musicMuted'), isTrue);
  expect(prefs.getBool('soundsMuted'), isFalse);
});

testWidgets('the old mute setting covers both until changed', (tester) async {
  SharedPreferences.setMockInitialValues({'muted': true});
  await start(tester);
  expect(Sound.musicMuted, isTrue);
  expect(Sound.soundsMuted, isTrue);
  await tester.tapAt(screen(Vector2(1500, 95)));

  await tester.pumpWidget(const SizedBox());
  await start(tester);
  expect(Sound.musicMuted, isFalse);
  expect(Sound.soundsMuted, isTrue);
});
```

(`SizedBox` wymaga dopisania do `show` w imporcie `flutter/widgets.dart`.)

W `map icons do not overlap each other or the speaker`: `hasLength(17)` → `hasLength(18)`, a w nazwie `the speaker` → `the mute buttons`. W `level icons pop in one by one` komentarz: `// The two mute buttons come last and do not pop in.`

- [ ] **Step 2: Uruchom testy**

Run: `flutter test test/game_test.dart`
Expected: FAIL, błąd kompilacji (brak `musicMuted`).

- [ ] **Step 3: `lib/sound.dart`**

`musicWanted => _onScreen && !musicMuted`; `setMusicMuted` ustawia flagę i woła `_updateMusic()`; `play` sprawdza `soundsMuted`.

- [ ] **Step 4: `lib/game.dart`**

- `onLoad`: `musicMuted = getBool('musicMuted') ?? getBool('muted') ?? false`, analogicznie `soundsMuted` z kluczem `'soundsMuted'`. Klucza `muted` nie zapisuj ani nie usuwaj.
- `toggleMusic` i `toggleSounds`: przełączają flagę, zapisują swój klucz, grają `'pop'`.
- `MapScene`: przycisk muzyki na `(1500, 95)`, dźwięków na `(1500, 260)`, dodane w tej kolejności, po ikonkach. Oba `minTouch`, białe koło `circle(0, 0, 54)`, wyłączony stan to obecna czerwona kreska. Głośnik jak teraz. Nutka: dwie główki `ink`, dwie laski i belka, w tym samym kole.

- [ ] **Step 5: Weryfikacja**

Run: `flutter test && flutter analyze`
Expected: wszystkie testy PASS, `No issues found!`

- [ ] **Step 6: Obejrzyj przyciski**

Uruchom grę lub wyrenderuj mapę do PNG i sprawdź, że nutka jest czytelna w obu stanach.
