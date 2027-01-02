# Dziecko samo wiesza ozdoby: plan wdrożenia

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Na poziomie 2 bombki i lampki zostają tam, gdzie dziecko je puści, i można je przewieszać oraz zdejmować.

**Architecture:** `Item` dostaje flagę `movable`: złapany, zwalnia swoje miejsce i przechodzi przez zwykłe `Level._drop`. `_TreeSpot` przestaje przyciągać, a `Lamp` staje się `Item`.

**Tech Stack:** Flutter, Flame, `flutter_test`. Bez nowych zależności.

**Spec:** `docs/superpowers/specs/2027-01-02-choinka-wieszanie-design.md`

## Global Constraints
- Dzieci 2-4 lat: bez napisów, każde pole dotyku co najmniej `minTouch` (140), także na choince.
- Bez nowych dźwięków, grafik i zapisu stanu; inne poziomy działają bez zmian.

## Review Focus
- Ozdoba przeciągana po ✓ (w trakcie konfetti): wisi dalej, nie odlatuje do zasobnika (Zadanie 1).
- Zdjęcie bombki po pojawieniu się ✓ i ponowne zawieszenie: nadal jeden przycisk ✓ (Zadanie 1).
- Dotknięcie lampki z lekkim drgnięciem palca: zmienia kolor, lampka nie spada (Zadanie 2).
- Lampka zawieszona po 8 bombkach albo przed nimi: nie wpływa na pojawienie się ✓ (Zadanie 2).
- Drugi palec na trzymanej ozdobie: ignorowany (robi to już `pointerDown`, test „a palm and a second finger”).

## Decyzje wykonawcze
- ✓ raz pokazany zostaje, nawet gdy bombkę się zdejmie.
- Lampki w zasobniku zawsze świecą; włącznik i tryby działają na te na choince.
- „Biegnące światełko” i „co druga” idą po kolorach (numer lampki), nie po położeniu.

---

### Task 1: bombki tam, gdzie upuszczone, i przewieszanie

**Files:**
- Modify: `lib/pieces.dart` (`Item`), `lib/levels.dart` (`Level`, `_TreeSpot`, `DressTree`)
- Test: `test/game_test.dart`

**Interfaces:**
- Produces: `Item(..., bool movable = false)`, pole `bool movable` (zmienne). `touchable => movable || spot == null`. W `down`, gdy `spot != null`: `spot!.used--; spot = null;`.
- Produces: `bool get Level.complete` (domyślnie `spots.every((s) => s.isFull)`), używane w `_drop` przed `filled()`.
- Produces: `Level.addItem(..., bool movable = false)`.

- [ ] **Step 1: Testy.** Usuń testy „a bauble hung on a lamp…” i pętlę „baubles … are never hidden”. Dodaj:

```dart
testWidgets('baubles stay where dropped, move and come off', (tester) async {
  await start(tester);
  final level = await open(tester, 1) as DressTree;
  final item = level.items.first;
  final lift = Vector2(0, -30);
  await drag(tester, item.home, Vector2(930, 500));
  expect(item.position.distanceTo(Vector2(930, 500) + lift), lessThan(1));
  await drag(tester, item.position.clone(), Vector2(1078, 650));
  expect(item.position.distanceTo(Vector2(1078, 650) + lift), lessThan(1));
  expect(level.spots.first.used, 1);
  expect(item.size.x * item.scale.x, greaterThanOrEqualTo(minTouch));
  await drag(tester, item.position.clone(), Vector2(700, 300));
  expect(item.spot, isNull);
  expect(level.spots.first.used, 0);
  expect(item.position.distanceTo(item.home), lessThan(1));
});

testWidgets('the tick appears once and locks the tree', (tester) async {
  await start(tester);
  final level = await open(tester, 1) as DressTree;
  for (var i = 0; i < 8; i++) {
    await follow(tester, level.nextHint()!);
  }
  final item = level.items.last;
  final count = level.children.whereType<TapPic>().length;
  await drag(tester, item.position.clone(), Vector2(700, 300));
  await drag(tester, item.home, Vector2(1000, 500));
  expect(level.children.whereType<TapPic>().length, count);
  await tester.tapAt(screen(Vector2(1500, 565)));
  await run(tester, .2);
  final at = item.position.clone();
  await drag(tester, at, Vector2(700, 300));
  expect(item.position.distanceTo(at), lessThan(1));
});
```

- [ ] **Step 2:** `flutter test --plain-name 'baubles stay'`. Oczekiwane: FAIL (bombka wskakuje na gotowe miejsce).
- [ ] **Step 3: Implementacja**
  - `Item` i `Level` według Interfaces.
  - `_TreeSpot`: `itemScale: .9` (pole dotyku ≥ 140), `rest(p) => p.clone()`; `reaches`: `d.y >= -360 && d.y <= 300 && d.x.abs() <= _half(d.y) + 50`.
  - Dotychczasowa lista `_free` staje się stałą listą punktów podpowiedzi. `DressTree.nextHint()`: gdy jest ✓, wskazuje ✓; inaczej pierwsza niezawieszona bombka i pierwszy punkt z listy, który nie ma zawieszonej bombki bliżej niż 85 (gdy brak, pierwszy z listy).
  - Bombki: `movable: true`.
  - `DressTree`: `complete => spots.first.isFull`; `filled()` dodaje ✓ tylko gdy `_tick == null`, na (1500, 565); `celebrate()` ustawia `movable = false` wszystkim `items`.
  - W teście „the tree takes eight baubles…” zmień pozycję ✓ na (1500, 565).
- [ ] **Step 4:** `flutter test`. Oczekiwane: wszystko przechodzi.
- [ ] **Step 5:** `git commit -am "Choinka: bombki zostają, gdzie upuszczone, i można je przewieszać"`

### Task 2: dziecko wiesza lampki

**Files:**
- Modify: `lib/levels.dart` (`Lamp`, `DressTree`)
- Test: `test/game_test.dart`

**Interfaces:**
- Consumes: `Item.movable`, `Level.complete`.
- Produces: `class Lamp extends Item` z `int color`; klucz `'lamp'`; konstruktor `Lamp(this.color, this.lit, {required super.onDrop, super.x, super.y})`.
- `DressTree.lamps` pozostaje osobną listą (nie trafia do `items`); drugie miejsce w `spots`: `'lamp'`, `capacity: 7`, `itemScale: 1`, `priority: 6`, ten sam kształt choinki.

- [ ] **Step 1: Test** (istniejący „lamps change colour…” zostaje bez zmian, poza tym, że stuka w lampki w zasobniku)

```dart
testWidgets('lamps are hung, moved, tapped and taken off', (tester) async {
  await start(tester);
  final level = await open(tester, 1) as DressTree;
  final lamp = level.lamps.first;
  final lift = Vector2(0, -30);
  expect(lamp.spot, isNull);
  await drag(tester, lamp.home, Vector2(950, 500));
  expect(lamp.position.distanceTo(Vector2(950, 500) + lift), lessThan(1));
  await drag(tester, lamp.position.clone(), Vector2(1050, 600));
  final at = lamp.position.clone();
  expect(at.distanceTo(Vector2(1050, 600) + lift), lessThan(1));
  final finger = await tester.startGesture(screen(at));
  await finger.moveTo(screen(at + Vector2(8, 8)));
  await finger.up();
  await run(tester, .5);
  expect(lamp.color, 1);
  expect(lamp.spot, isNotNull);
  expect(lamp.position.distanceTo(at), lessThan(1));
  await drag(tester, at, Vector2(700, 300));
  expect(lamp.spot, isNull);
  expect(lamp.position.distanceTo(lamp.home), lessThan(1));
});
```

  W teście „the tick appears once…” przed pętlą zawieś jedną lampkę (`drag` z `level.lamps.first.home` na (1000, 500)) i sprawdź po pętli, że jest dokładnie jeden nowy `TapPic` względem stanu sprzed niej.

- [ ] **Step 2:** `flutter test --plain-name 'lamps are hung'`. Oczekiwane: błąd kompilacji (brak `Lamp.spot`).
- [ ] **Step 3: Implementacja**
  - `Lamp`: rozmiar `minTouch`, `movable: true`. Dotknięcie kontra przeciągnięcie: palec, który nie odsunął się od punktu dotknięcia o więcej niż 20, to dotknięcie. Wtedy `up()` zmienia kolor i przywraca poprzednie `position`, `spot` (z `used++`), skalę i priorytet (10 w zasobniku), bez wołania `onDrop`. Inaczej `super.up()`. Zmiana koloru przenosi się z `down` do `up`.
  - Zasobnik: lampka `i` na `x = i.isEven ? 1360 : 1500`, `y = 130 + 145 * (i ~/ 2)`. Włącznik na (1360, 730), przycisk trybu na (1500, 730). Popraw te pozycje w teście „lamps change colour…”. `_lampsAt` znika.
  - `lit`: `lamp.spot == null || (lightsOn && lampLit(mode, i, _time))`.
  - `celebrate()` blokuje także lampki.
- [ ] **Step 4:** `flutter test`. Oczekiwane: wszystko przechodzi, w tym „level 2 … fits” na 3 rozmiarach.
- [ ] **Step 5:** `flutter test tool/render_boards_test.dart`, obejrzyj `build/boards/tablet-2-1.png` i `phone-2-1.png`: lampki, przyciski i bombki się nie nakładają.
- [ ] **Step 6:** `git commit -am "Choinka: dziecko samo wiesza, przewiesza i zdejmuje lampki"`
