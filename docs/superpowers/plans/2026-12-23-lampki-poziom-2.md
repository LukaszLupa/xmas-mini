# Lampki i więcej baniek na poziomie 2: plan wdrożenia

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Poziom 2 (`DressTree`) dostaje 8 baniek, 7 klikanych lampek, włącznik, tryby świecenia i koniec przyciskiem ✓.

**Architecture:** Całość zostaje w `DressTree` w `lib/levels.dart`, z nową klasą `Lamp` obok niego. To, czy lampka świeci, liczy czysta funkcja `lampLit`, więc tryby da się testować bez ekranu.

**Tech Stack:** Flutter, Flame, `flutter_test`. Bez nowych zależności.

**Spec:** `docs/superpowers/specs/2026-12-23-lampki-poziom-2-design.md`

## Global Constraints
- Dzieci 2-4 lat: obrazki zamiast napisów, każde pole dotyku co najmniej `minTouch` (140).
- Migotanie powolne i łagodne: nie szybciej niż jedno błyśnięcie na sekundę w tym samym miejscu.
- Nie zmieniamy innych poziomów, dźwięków ani zapisu postępów.
- Projekt nie jest repozytorium git, więc plan nie ma commitów. Sprawdzeniem po każdym zadaniu jest `flutter test`.

## Review Focus
- Bańka upuszczona na lampkę: zawiesza się, a lampkę nadal da się kliknąć (Zadanie 2).
- Tryb wciśnięty przy zgaszonych lampkach: lampki się zapalają, żeby dziecko widziało efekt (Zadanie 2).
- Dwa szybkie dotknięcia ✓: jedna gwiazda i jeden powrót na mapę (Zadanie 1; `finish()` już ma `if (done) return`).
- Dotknięcie pustego tray po zawieszeniu wszystkich baniek: poziom się nie kończy sam (Zadanie 1).
- Lampka klikana 8 razy: kolory wracają w kółko, bez błędu zakresu (Zadanie 2).

---

### Task 1: 8 baniek i koniec przyciskiem ✓

**Files:**
- Modify: `lib/art.dart` (kolory), `lib/levels.dart` (`Level`, `DressTree`)
- Test: `test/game_test.dart`

**Interfaces:**
- Produces: `const rainbow = <Color>[red, orange, yellow, green, blue, indigo, violet]` w `art.dart`, gdzie `orange = Color(0xFFFF9F45)`, `indigo = Color(0xFF5C6BC0)`, `violet = Color(0xFFB07BE0)`.
- Produces: `void Level.filled()`, domyślnie wywołuje `finish()`.

- [ ] **Step 1: Test**

```dart
testWidgets('the tree takes eight baubles and waits for the tick', (tester) async {
  await start(tester);
  final level = await open(tester, 1);
  expect(level.items, hasLength(8));
  for (var i = 0; i < 8; i++) {
    await follow(tester, level.nextHint()!);
  }
  await run(tester, 5);
  expect(level.done, isFalse);
  final tick = screen(Vector2(1450, 750));
  await tester.tapAt(tick);
  await tester.tapAt(tick);
  expect(level.done, isTrue);
  await run(tester, level.finishTime + .5);
  expect(game.scene, isA<MapScene>());
  expect(game.done, {1});
});
```

- [ ] **Step 2:** `flutter test --plain-name 'eight baubles'`. Oczekiwane: FAIL (4 elementy zamiast 8).
- [ ] **Step 3: Implementacja**
  - W `Level._drop` zamiast `finish()` wywołaj `filled()`.
  - `_TreeSpot`: `capacity: 8`.
  - 8 baniek w kolorach `[...rainbow, Color(0xFFFF7BAC)]`, `k: .92`, `x` = 230 / 430 (na przemian), `y` = 250, 420, 590, 760.
  - `DressTree.filled()` dodaje `tickButton(finish, 1450, 750)`.
  - `DressTree.nextHint()`: gdy przycisk ✓ już jest, zwraca `(tick.position, null)`, w przeciwnym razie `super.nextHint()`.
- [ ] **Step 4:** `flutter test`. Oczekiwane: wszystko przechodzi, w tym „level 2 … by following the hints”.

### Task 2: lampki, włącznik i tryby

**Files:**
- Modify: `lib/levels.dart`, `lib/art.dart` (rysunek żarówki), `tool/render_boards_test.dart`
- Test: `test/game_test.dart`

**Interfaces:**
- Consumes: `rainbow` z Zadania 1.
- Produces:
  - `enum LampMode { steady, blink, alternate, chase }`
  - `bool lampLit(LampMode mode, int i, double t)`
  - `class Lamp extends Pic with Touchable` z polem `int color` (indeks w `rainbow`)
  - w `DressTree`: `final lamps = <Lamp>[]`, `bool lightsOn = true`, `LampMode mode = LampMode.steady`
  - `Painter bulb(Color color, double glow)` w `art.dart`, `glow` od 0 do 1

- [ ] **Step 1: Testy**

```dart
test('lamp modes', () {
  for (var i = 0; i < 7; i++) {
    expect(lampLit(LampMode.steady, i, 3.3), isTrue);
  }
  expect(lampLit(LampMode.blink, 0, .5), isTrue);
  expect(lampLit(LampMode.blink, 0, 1.5), isFalse);
  expect(lampLit(LampMode.alternate, 0, .5), isTrue);
  expect(lampLit(LampMode.alternate, 1, .5), isFalse);
  expect(lampLit(LampMode.alternate, 1, 1.5), isTrue);
  expect([for (var i = 0; i < 7; i++) lampLit(LampMode.chase, i, .6)],
      [false, true, false, false, false, false, false]);
});

testWidgets('lamps change colour, switch off and change mode', (tester) async {
  await start(tester);
  final level = await open(tester, 1) as DressTree;
  expect(level.lamps.map((l) => l.color), [0, 1, 2, 3, 4, 5, 6]);
  final lamp = level.lamps.last;
  await tester.tapAt(screen(lamp.position));
  expect(lamp.color, 0);
  final power = screen(Vector2(1450, 330)), modes = screen(Vector2(1450, 540));
  await tester.tapAt(power);
  expect(level.lightsOn, isFalse);
  await tester.tapAt(modes);
  expect(level.lightsOn, isTrue);
  expect(level.mode, LampMode.blink);
  for (var i = 0; i < 3; i++) {
    await tester.tapAt(modes);
  }
  expect(level.mode, LampMode.steady);
});

testWidgets('a bauble hung on a lamp leaves it clickable', (tester) async {
  await start(tester);
  final level = await open(tester, 1) as DressTree;
  final lamp = level.lamps[4];
  await drag(tester, level.items.first.home, lamp.position);
  expect(level.items.first.spot, isNotNull);
  await tester.tapAt(screen(lamp.position));
  expect(lamp.color, 5);
});
```

- [ ] **Step 2:** `flutter test --plain-name 'lamp'`. Oczekiwane: błąd kompilacji (brak `lampLit`).
- [ ] **Step 3: Implementacja**
  - `lampLit`: `steady` zawsze; `blink` gdy `t % 2 < 1`; `alternate` gdy `(t.floor() + i).isEven`; `chase` gdy `(t / .5).floor() % 7 == i`.
  - 7 lampek, rozmiar `minTouch`, `priority: 6` (nad bańkami, które mają 5), pozycje: (1000,250), (915,395), (1085,395), (845,545), (1000,545), (1155,545), (1000,695).
  - `Lamp`: dotknięcie daje `color = (color + 1) % 7` i `Sound.play('pop')`. Jasność dochodzi płynnie do 0 lub 1 (±`dt * 4`), jak `_turn` w `MemoryCard`. Zgaszona żarówka jest przyciemnionym kolorem, nie szarością.
  - Jeden licznik czasu w `DressTree.update` (z `super.update`), zerowany przy zmianie trybu.
  - Włącznik: `TapPic` na (1450,330), rozmiar `minTouch`; włączony ma żółtą obwódkę i jasną żarówkę, wyłączony szarą.
  - Przycisk trybu: `TapPic` na (1450,540); przełącza na następny `LampMode`, ustawia `lightsOn = true`. Ma inny obrazek dla każdego z 4 trybów.
  - `tool/render_boards_test.dart`: dodaj `1` na początek listy poziomów w pętli.
- [ ] **Step 4:** `flutter test`. Oczekiwane: wszystko przechodzi, w tym „level 2 … fits” na 3 rozmiarach.
- [ ] **Step 5:** `flutter test tool/render_boards_test.dart`, potem obejrzyj `build/boards/tablet-2-1.png` i `phone-2-1.png`: lampki leżą na choince, przyciski i bańki się nie zasłaniają. W razie potrzeby popraw pozycje i powtórz Step 4.
