# Menu na stronach: plan wdrożenia

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menu główne pokazuje 8 poziomów w siatce 4×2, strony przełączają strzałki na dole.

**Architecture:** `ChristmasGame` pamięta numer strony. `MapScene` przy zmianie strony wymienia tylko ikonki i strzałki; ozdoby zostają.

**Tech Stack:** Flutter, Flame, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-23-menu-strony-design.md`

## Global Constraints

- 8 poziomów na stronę, numeracja 1-16 bez zmian.
- Na pierwszej stronie tylko ▶, na ostatniej tylko ◀. Bez zapętlania i przesuwania palcem.
- Bez nowych dźwięków, bibliotek i zapisu strony na dysku.
- Projekt nie jest repozytorium git: bez commitów.

## Review Focus

- Kilka szybkich dotknięć strzałki: strona nie wychodzi poza zakres, ikonki się nie dublują.
- Dotknięcie strzałki podczas koła przejścia: strona się nie zmienia (pilnuje tego `_entering` w `pointerDown`).
- Wszystkie poziomy ukończone: gra startuje na stronie 1.
- Sugerowany poziom na innej stronie: nic nie pulsuje.
- Wąski i szeroki ekran: strzałki i ikonki się nie nakładają.

---

### Task 1: Strony w menu

**Files:**
- Modify: `lib/game.dart` (`ChristmasGame`, `MapScene`)
- Modify: `test/game_test.dart`, `tool/render_boards_test.dart`, `README.md` (tylko jeśli opisuje układ menu)

**Interfaces:**
- Produces: `static const MapScene.perPage = 8;`, `int ChristmasGame.page` (od 0), prywatne `MapScene._showPage()`.

**Układ (świat 1600×900):**
- Ikonka `i` na stronie, `slot = i % 8`: `x = 340 + 310 * (slot % 4)`, `y = 230 + 310 * (slot ~/ 4)`, `k: 1.2`, opóźnienie `popIn(slot * .04)`.
- Strzałki: `TapPic` rozmiaru `minTouch`, `y: 800`, ◀ `x: 660`, ▶ `x: 940`; białe koło i niebieski trójkąt.
- Przyciski dźwięku bez zmian.

- [ ] **Step 1: Nowe testy w `test/game_test.dart`**

```dart
List<TapPic> pics() => game.scene!.children.whereType<TapPic>().toList();
const prev = (660.0, 800.0), next = (940.0, 800.0);
Future<void> tapAt(WidgetTester tester, (double, double) p) async {
  await tester.tapAt(screen(Vector2(p.$1, p.$2)));
  await run(tester, 1);
}

testWidgets('arrows turn the pages and stop at the ends', (tester) async {
  await start(tester);
  await run(tester, 1);
  final santa = game.scene!.children.whereType<SantaFlight>().single;
  expect(pics(), hasLength(11)); // 8 icons, 1 arrow, 2 mute buttons
  await tapAt(tester, prev);
  expect(game.page, 0);
  await tapAt(tester, next);
  expect(game.page, 1);
  expect(pics(), hasLength(11));
  await tapAt(tester, next);
  expect(game.page, 1);
  expect(game.scene!.children.whereType<SantaFlight>().single, same(santa));
  await tapAt(tester, (340, 230));
  await run(tester, .5);
  expect((game.scene! as Level).index, 8);
});

testWidgets('quick taps on an arrow do not double the icons', (tester) async {
  await start(tester);
  await run(tester, 1);
  for (var i = 0; i < 3; i++) {
    await tester.tapAt(screen(Vector2(940, 800)));
  }
  await run(tester, 1);
  expect(game.page, 1);
  expect(pics(), hasLength(11));
});

testWidgets('the menu returns to the page of the last level', (tester) async {
  await start(tester);
  await open(tester, 12);
  game.showMap();
  await run(tester, .3);
  expect(game.page, 1);
});

testWidgets('the game starts on the first unfinished page', (tester) async {
  SharedPreferences.setMockInitialValues({
    'stars': [for (var i = 0; i < 8; i++) '$i'],
  });
  await start(tester);
  expect(game.page, 1);
});

testWidgets('with everything finished the game starts on page one', (
  tester,
) async {
  SharedPreferences.setMockInitialValues({
    'stars': [for (var i = 0; i < 16; i++) '$i'],
  });
  await start(tester);
  expect(game.page, 0);
});
```

- [ ] **Step 2: Popraw istniejące testy**
  - `level icons pop in one by one`: `take(8)`.
  - `icons that are not visible yet cannot be tapped`: dotknięcie w `(1270, 540)`.
  - `a tapped icon opens its level through the circle`: dotknięcia `(340, 230)` i `(650, 230)`.
  - `Santa does not block the icon under him`: czekaj do `santa.position.x >= 650`, dotknij `(650, 230)`, oczekuj `index` 1.
  - `map icons do not overlap…`: pętla po obu stronach (`game.page = 0/1; game.showMap();`), `hasLength(11)`, sprawdź też rozmiary `Size(1280, 800)` i `Size(915, 412)`.
  - Inne testy dotykające mapy po współrzędnych lub indeksie `TapPic`, które nie przejdą: dostosuj do układu.

- [ ] **Step 3:** `flutter test test/game_test.dart` — oczekiwane: FAIL (brak `page`).

- [ ] **Step 4: Implementacja w `lib/game.dart`**
  - `int page = 0;` w `ChristmasGame`.
  - W `onLoad`, po wczytaniu gwiazdek: strona pierwszego nieukończonego poziomu, a gdy wszystkie ukończone, 0.
  - `openLevel`: `page = index ~/ MapScene.perPage`.
  - `MapScene.onLoad`: ozdoby i przyciski dźwięku raz, potem `_showPage()`.
  - `_showPage()`: usuwa poprzednie ikonki i strzałki (trzymane w liście w `MapScene`), dodaje te z `game.page`. Strzałka woła `Sound.play('pop')`, zmienia `game.page` z `clamp(0, ostatnia)` i woła `_showPage()` tylko przy faktycznej zmianie.
  - Pulsowanie sugerowanego poziomu bez zmian (działa, gdy jest na stronie).
  - Usuń komentarz o „four icons of the last row”.
  - Test `level icons pop in` bierze pierwsze 8 `TapPic`: ikonki dodawaj przed przyciskami dźwięku.

- [ ] **Step 5:** `flutter test` i `flutter analyze` — oczekiwane: wszystko przechodzi, brak uwag.

- [ ] **Step 6: Zrzuty.** W `tool/render_boards_test.dart` zmień dotknięcie `map-iris` na `(960, 540)`, po nim nic więcej nie zmieniaj; przed tym dotknięciem dodaj dotknięcie `(940, 800)`, `wait(1)`, `shot('map-2')` i powrót `(660, 800)`, `wait(1)`. Uruchom `flutter test tool/render_boards_test.dart` i obejrzyj `build/boards/*-map*.png`.
