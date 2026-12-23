# Świąteczne menu i animacje: plan wdrożenia

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menu główne dostaje łańcuchy, choinki i lecącego Mikołaja, ikonki poziomów są animowane, a do poziomu wchodzi się przez zamykające się i otwierające koło.

**Architecture:** Ozdoby to nowy plik `lib/festive.dart`, dodawany tylko w `MapScene`. Przejście to komponent `Iris` w świecie gry, uruchamiany przez nowe `ChristmasGame.enter`. `openLevel` i `showMap` nadal przełączają scenę natychmiast, więc obecne testy poziomów się nie zmieniają.

**Tech Stack:** Flutter, Flame 1.38, `flutter_test`. Bez nowych zależności.

**Spec:** `docs/superpowers/specs/2026-12-23-animacje-menu-design.md`

## Global Constraints
- Ozdoby tylko w `MapScene`. Powrót do menu bez koła. Bez nowych dźwięków, ustawień i bibliotek.
- Ozdoby nie są `Touchable`, więc nie przejmują dotyku.
- Lampki migają nie częściej niż raz na sekundę (`lampLit(LampMode.alternate, i, t)` z `lib/levels.dart`).
- Rozmiar ekranu zawsze z `game.camera.visibleWorldRect`, odczytywany na bieżąco (telefon pokazuje więcej niż 1600 x 900).
- Projekt nie jest repozytorium git, więc plan nie ma commitów.
- **Pełne sprawdzenie** po każdym zadaniu: `flutter test` i `flutter analyze`, uruchomione równocześnie. Oczekiwane: `All tests passed!` i `No issues found!`. Przed zmianami: 180 testów, ok. 20 s. W trakcie pracy wystarczy `flutter test --plain-name '<nazwa testu>'`.

## Review Focus
- Dotknięcie ekranu, gdy ikonki mają jeszcze skalę 0: nic się nie otwiera. Flame uznaje, że komponent o skali 0 zawiera każdy punkt (Zadanie 1).
- Szybkie dotknięcie dwóch ikonek: otwiera się tylko pierwsza (Zadanie 2).
- Przycisk domku trzymany drugim palcem podczas wyboru planszy: nie cofa do menu w trakcie przejścia (Zadanie 2).
- Dotknięcie ikonki pod lecącym Mikołajem: poziom się otwiera (Zadanie 3).
- Wąski, szeroki telefon (915 x 412): łańcuchy są przy prawdziwych rogach, a Mikołaj startuje i kończy poza ekranem (Zadanie 3).

---

### Task 1: Wejście ikonek

**Files:**
- Modify: `lib/pieces.dart` (`Pic`, `TapPic`), `lib/game.dart` (`MapScene.onLoad`)
- Test: `test/game_test.dart`

**Interfaces:**
- Produces: `void Pic.popIn(double delay, {void Function()? onDone})`; `TapPic.touchable` zwraca `scale.x > .5`.

- [ ] **Step 1: Napisz testy**

```dart
testWidgets('level icons pop in one by one', (tester) async {
  await start(tester);
  game.showMap();
  await run(tester, .3);
  // The speaker is the last TapPic and does not pop in.
  final icons = game.scene!.children.whereType<TapPic>().take(15).toList();
  expect(icons.first.scale.x, greaterThan(icons.last.scale.x));
  expect(icons.last.scale.x, 0);
  await run(tester, .8);
  for (final icon in icons.skip(1)) {
    expect(icon.scale.x, closeTo(1, .001));
  }
  // The suggested level pulses only now.
  await run(tester, .5);
  expect(icons.first.scale.x, greaterThan(1.01));
});

testWidgets('icons that are not visible yet cannot be tapped', (tester) async {
  await start(tester);
  game.showMap();
  await run(tester, .2);
  expect(game.scene!.isMounted, isTrue);
  await tester.tapAt(screen(Vector2(1440, 600)));
  await run(tester, 1.2);
  expect(game.scene, isA<MapScene>());
});
```

- [ ] **Step 2: Uruchom oba testy.** Oczekiwane: pierwszy FAIL (skala od razu wynosi 1). Drugi pilnuje pułapki ze skalą 0 i przechodzi już teraz.
- [ ] **Step 3: Dodaj `popIn` do `Pic`.** Ustawia skalę 0 i dodaje `ScaleEffect.to(1)`: 0,35 s, `Curves.easeOutBack`, `startDelay: delay`, `onComplete: onDone`.
- [ ] **Step 4: Nadpisz `touchable` w `TapPic`.** Komentarz: Flame uznaje, że komponent o skali 0 zawiera każdy punkt.
- [ ] **Step 5: W `MapScene.onLoad` wywołaj `node.popIn(i * .04)` dla każdej ikonki** (razem 0,91 s). Obecne pulsowanie podpowiadanego poziomu przenieś do `onDone`. Przycisk dźwięku bez zmian.
- [ ] **Step 6: Pełne sprawdzenie.**

### Task 2: Kliknięcie i przejście kołem

**Files:**
- Modify: `lib/pieces.dart` (`Pic.press`, `Iris`), `lib/game.dart` (`enter`, `pointerDown`, `MapScene`), `lib/picker.dart` (`onTap`)
- Test: `test/game_test.dart`

**Interfaces:**
- Consumes: `Pic.popIn` z Zadania 1.
- Produces:
  - `void Pic.press()`: usuwa efekty skali, potem ugięcie do `Vector2(1.15, .8)` w 0,1 s i powrót do 1 w 0,15 s, równocześnie podskok o 25 w górę i z powrotem w tym samym czasie.
  - `class Iris extends Component with HasGameReference<ChristmasGame>`, konstruktor `Iris(Vector2 at, void Function() onCovered)`, priorytet 100, stała `static const duration = .95`.
  - `void ChristmasGame.enter(Pic from, int index, [int? board])`.

- [ ] **Step 1: Napisz testy i popraw istniejący**

```dart
testWidgets('a tapped icon opens its level through the circle', (
  tester,
) async {
  await start(tester);
  await run(tester, 1);
  await tester.tapAt(screen(Vector2(190, 170)));
  await tester.tapAt(screen(Vector2(460, 170)));
  await run(tester, .4);
  expect(game.scene, isA<MapScene>());
  expect(game.world.children.whereType<Iris>(), hasLength(1));
  await run(tester, .8);
  expect((game.scene! as Level).index, 0);
  expect(game.world.children.whereType<Iris>(), isEmpty);
});

testWidgets('a held home button does not interrupt entering a board', (
  tester,
) async {
  await start(tester);
  game.openLevel(9);
  await run(tester, .3);
  final home = await tester.startGesture(
    screen(Vector2(95, 95)),
    pointer: 11,
  );
  await run(tester, .7);
  final card = game.scene!.children.whereType<TapPic>().last;
  await tester.tapAt(screen(card.position), pointer: 12);
  await run(tester, 1.5);
  expect((game.scene! as Level).index, 9);
  await home.up();
});
```

W teście `a level with several boards starts with a choice` po dotknięciu karty zmień `run(tester, .3)` na `run(tester, 1.2)`.

- [ ] **Step 2: Uruchom nowe testy.** Oczekiwane: błąd kompilacji, bo nie ma `Iris`.
- [ ] **Step 3: Dodaj `Pic.press` i `Iris`.**
  - Przebieg `Iris`: 0,25 s czekania (widać podskok), 0,35 s zamykania, jedno wywołanie `onCovered`, 0,35 s otwierania, `removeFromParent`.
  - Rysunek: `visibleWorldRect` bez koła o środku `at` (`PathFillType.evenOdd`), kolor `Color(0xFFF4FAFF)`. Największy promień to odległość do najdalszego rogu, przebieg `Curves.easeInOut`.
  - W `update` licz `min(dt, .05)`, bo ładowanie planszy potrafi zająć jedną długą klatkę i otwieranie by przepadło.
- [ ] **Step 4: Dodaj `ChristmasGame.enter`.**
  - Gdy `Iris` już trwa, nic nie robi.
  - Woła `up()` na wszystkich trzymanych elementach i czyści `_fingers`, potem `from.press()`, `Sound.play('pop')` i dodaje `Iris(from.position.clone(), () => openLevel(index, board))` do `world`.
  - Trzymaj `Iris? _iris`. „Trwa” znaczy: `_iris` istnieje i `!_iris!.isRemoved`. Uwaga: przed zamontowaniem w następnej klatce też ma się liczyć jako trwające.
  - `pointerDown` kończy się od razu, gdy koło trwa.
- [ ] **Step 5: Użyj `enter` w `onTap` ikonek w `MapScene` i kart w `Picker`** (wzorzec `late final TapPic node`, jak w `lib/levels.dart:181`). Usuń tam osobne `Sound.play('pop')`.
- [ ] **Step 6: Pełne sprawdzenie.**

### Task 3: Ozdoby

**Files:**
- Create: `lib/festive.dart`
- Modify: `lib/game.dart` (`MapScene.onLoad`), `tool/render_boards_test.dart`
- Test: `test/game_test.dart`

**Interfaces:**
- Consumes: `lampLit`, `LampMode`, `rainbow` z `levels.dart`; `bulb`, `tree`, `santa`, `sleigh`, `reindeer`, `sack`, `scaled`, `cached`, `stroke` z `art.dart`; `enter` z Zadania 2.
- Produces:
  - `class Garlands extends Component`, priorytet -1, pole `final List<(bool right, bool bottom)> corners` (2 różne, losowe).
  - `class Trees extends Component`, priorytet -2.
  - `class SantaFlight extends PositionComponent`, priorytet 50, `bool get flying`.

- [ ] **Step 1: Napisz testy**

```dart
testWidgets('the menu has garlands in two different corners', (tester) async {
  await start(tester);
  for (var i = 0; i < 10; i++) {
    game.showMap();
    await run(tester, .1);
    final garlands = game.scene!.children.whereType<Garlands>().single;
    expect(garlands.corners.toSet(), hasLength(2));
  }
});

for (final size in const [Size(1280, 800), Size(915, 412)]) {
  testWidgets('Santa flies over the menu in an arc on $size', (tester) async {
    await start(tester, size: size);
    final santa = game.scene!.children.whereType<SantaFlight>().single;
    final view = game.camera.visibleWorldRect;
    expect(santa.flying, isFalse);
    while (!santa.flying) {
      await run(tester, .05);
    }
    final path = <Vector2>[];
    while (santa.flying) {
      path.add(santa.position.clone());
      await run(tester, .05);
    }
    expect(path.length * .05, closeTo(6, .2));
    expect(path.first.x, lessThan(view.left - 150));
    expect(path.last.x, greaterThan(view.right + 150));
    for (var i = 1; i < path.length; i++) {
      expect(path[i].x, greaterThan(path[i - 1].x));
    }
    final middle = path[path.length ~/ 2];
    expect(middle.y, lessThan(path.first.y - 100));
    expect(middle.y, lessThan(path.last.y - 100));
    await run(tester, 14);
    expect(santa.flying, isFalse);
    await run(tester, 12);
    expect(santa.flying, isTrue);
  });
}

testWidgets('Santa does not block the icon under him', (tester) async {
  await start(tester);
  final santa = game.scene!.children.whereType<SantaFlight>().single;
  while (!santa.flying || santa.position.x < 730) {
    await run(tester, .05);
  }
  await tester.tapAt(screen(Vector2(730, 170)));
  await run(tester, 1.2);
  expect((game.scene! as Level).index, 2);
});
```

- [ ] **Step 2: Uruchom nowe testy.** Oczekiwane: błąd kompilacji, bo nie ma `lib/festive.dart`.
- [ ] **Step 3: Dodaj `Garlands`.** Rysuj wzór dla lewego górnego rogu i odbijaj go skalą -1 w pozostałych. Od rogu 3 zwisy po 160 wzdłuż górnej krawędzi i 2 zwisy po 160 wzdłuż bocznej, wygięte o 45 w głąb ekranu. Pod sznurem (`stroke(ink, 5)`) pas zieleni (`stroke(green, 16)`). Na każdym zwisie 3 lampki `scaled(bulb(kolor, świeci ? 1 : 0), .32)` w kolorach `rainbow`.
- [ ] **Step 4: Dodaj `Trees`.** Jedna choinka z `cached(tree, 620, 780, 1)`, rysowana w punktach `(x, y, skala)`: `(-130, 640, .5)`, `(20, 700, .38)`, `(325, 690, .4)`, `(595, 590, .36)`, `(865, 700, .42)`, `(1135, 600, .36)`, `(1430, 600, .7)`, `(1560, 730, .42)`, `(1740, 650, .55)`. Skrajne widać tylko na szerokich ekranach.
- [ ] **Step 5: Dodaj `SantaFlight`.**
  - Rysunek w lewo od reniferów: Mikołaj, worek, sanie i renifer w proporcjach z `sleighPicture` (`lib/scenes.dart`), z linką od sań do renifera, całość w skali 0,6, przez `cached`. Poza lotem nic nie rysuje.
  - Pierwszy lot po 4 s, lot trwa 6 s, przerwa `15 + random * 10` s.
  - Dla postępu `p` od 0 do 1: `x` liniowo od `view.left - 250` do `view.right + 250`, `y = 380 - 230 * sin(pi * p)`. `angle` zgodny z kierunkiem lotu.
- [ ] **Step 6: Dodaj wszystkie trzy w `MapScene.onLoad`.**
- [ ] **Step 7: Rozszerz `tool/render_boards_test.dart`.** Przed `shot('map')` odczekaj 1,2 s. Dodaj `map-santa` (Mikołaj w połowie lotu) i `map-iris` (0,45 s po dotknięciu ikonki, potem odczekaj 1 s).
- [ ] **Step 8: Pełne sprawdzenie i równocześnie `flutter test tool/render_boards_test.dart`.** Obejrzyj `build/boards/{tablet,phone}-{map,map-santa,map-iris}.png`: numery i gwiazdki czytelne, przycisk dźwięku na wierzchu, łańcuchy w rogach, Mikołaj skierowany w prawo. Położenie choinek i zwisów wolno tu poprawić.
- [ ] **Step 9: Sprawdź na tablecie, jeśli jest podłączony (`flutter devices`):** `flutter run --profile`, płynność menu podczas lotu i przejścia. Bez urządzenia napisz wprost, że to niesprawdzone.
