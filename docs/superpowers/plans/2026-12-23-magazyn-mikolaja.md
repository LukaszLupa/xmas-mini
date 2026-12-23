# Poziom 16, Magazyn Mikołaja: plan wdrożenia

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Nowy poziom, w którym dziecko przenosi prezenty z 3 taśm do rosnących sań i wysyła Mikołaja do dzieci.

**Architecture:** `lib/warehouse.dart` zawiera zasady jednej linii (`BeltLine`, bez rysowania, jak `Railway`) oraz poziom `WarehouseLevel`. Prezenty na ekranie dziedziczą po istniejącym `Item`, więc podnoszenie i powrót działają jak w innych poziomach. Tło z elfami jest osobno w `lib/warehouse_scenery.dart`.

**Tech Stack:** Flutter, Flame, `flutter_test`. Bez nowych zależności.

**Spec:** `docs/superpowers/specs/2026-12-23-magazyn-mikolaja-design.md`

## Global Constraints
- Dzieci 2-4 lat: bez przegranej, czasu, punktów i napisów; każde pole dotyku co najmniej `minTouch` (140).
- Strefa mieści 10 prezentów, lampka mruga od 5, najwyżej raz na sekundę i bez dźwięku.
- Sanie rosną przez pierwsze 15 prezentów; poza ekranem są 2,5 s.
- Poziom trafia na koniec `levels` (indeks 15), żeby zapisane gwiazdki pozostały ważne.
- Bez nowych dźwięków. Pozostałe poziomy bez zmian.
- Projekt nie jest repozytorium git, więc nie ma commitów. Każde zadanie kończą `flutter test` i `flutter analyze` bez błędów.

## Review Focus
- Prezent wzięty z taśmy przy pełnej strefie i upuszczony obok: wraca na taśmę, w strefie nadal jest 10 (Zadanie 1).
- Prezent trzymany w chwili odlotu sań: po upuszczeniu wraca, nie znika (Zadanie 2).
- Szybkie podwójne dotknięcie wysyłania: jeden lot (Zadanie 2).
- Dwa palce niosą dwa prezenty naraz: oba trafiają do sań (Zadanie 2).
- Więcej niż 15 prezentów: sanie je przyjmują, ale już nie rosną (Zadanie 2).

## Układ (świat 1600 x 900)
| Element | Położenie |
|---|---|
| Środki linii: niebieska, czerwona, zielona | y = 270, 500, 730 |
| Maszyna 180 x 180, lampka na górze | x = 140 |
| Taśma | x od 230 do 570 |
| Strefa z białą linią | x od 585 do 960, y linii ± 100 |
| Miejsca w strefie: 2 rzędy po 5 | x = 640 + 64 · kolumna (+14 w drugim rzędzie), y linii ∓ 46, przesunięcie do 5 |
| Prezent | rysunek `scaled(present(color), .58)`, pole dotyku 140 x 140 |
| Sanie z Mikołajem, dół stoi na podłodze | x = 1290, y = 690, skala od .5 do 1 |
| Pole upuszczania, stałe przy każdym rozmiarze sań | `Rect.fromLTRB(1010, 300, 1580, 720)` |
| Przycisk wysyłania / ✓ | (1180, 790) / (1420, 790) |

---

### Task 1: Zasady linii produkcyjnej

**Files:**
- Create: `lib/warehouse.dart`
- Test: `test/warehouse_test.dart`

**Interfaces:**
- Produces:
```dart
class Gift {
  double at;      // droga przebyta na taśmie
  int? slot;      // miejsce w strefie; null = na taśmie
  bool held;
}

class BeltLine {
  BeltLine(this.color, {required double first}); // first: gdzie leży pierwszy prezent
  static const capacity = 10, warnAt = 5;
  static const length = 340.0, speed = 40.0, gap = 280.0; // nowy prezent co 7 s
  final Color color;
  final List<Gift> gifts;
  double moved;               // przesuw taśmy, także do rysowania
  int get count;              // prezenty z miejscem w strefie, także trzymane
  bool get full;              // count == capacity
  bool get warning;           // count >= warnAt
  List<Gift> update(double dt); // zwraca prezenty, które właśnie spadły
  void take(Gift gift);
  void giveBack(Gift gift);
  void deliver(Gift gift);
}
```

- [x] **Step 1: Testy**

```dart
void run(BeltLine line, double seconds) {
  for (var t = 0.0; t < seconds; t += .05) {
    line.update(.05);
  }
}

test('a full zone holds ten and stops only its belt', () {
  final line = BeltLine(blue, first: 40), other = BeltLine(red, first: 150);
  expect(line.gifts, hasLength(1));
  run(line, 90);
  run(other, 20);
  expect(line.count, 10);
  expect(line.gifts.map((g) => g.slot).nonNulls.toSet(), hasLength(10));
  final moved = line.moved, others = other.moved;
  run(line, 20);
  run(other, 5);
  expect(line.moved, moved);
  expect(other.moved, greaterThan(others));
  final gift = line.gifts.firstWhere((g) => g.slot == 3);
  line.take(gift);
  expect(line.full, isTrue);
  line.deliver(gift);
  expect(line.count, 9);
  run(line, 20);
  expect(line.count, 10);
  expect(line.moved, greaterThan(moved));
});

test('the lamp warns from five gifts', () {
  final line = BeltLine(blue, first: 40);
  while (line.count < 5) {
    expect(line.warning, isFalse);
    line.update(.05);
  }
  expect(line.warning, isTrue);
  line.deliver(line.gifts.firstWhere((g) => g.slot != null));
  expect(line.warning, isFalse);
});

test('a gift taken from the belt goes to the zone when missed', () {
  final line = BeltLine(blue, first: 40);
  final gift = line.gifts.single;
  line.take(gift);
  expect(gift.slot, isNotNull);
  line.giveBack(gift);
  expect(gift.held, isFalse);
  expect(line.count, 1);
});

test('with a full zone it goes back to the belt', () {
  final line = BeltLine(blue, first: 40);
  run(line, 90);
  final gift = line.gifts.firstWhere((g) => g.slot == null);
  final at = gift.at;
  line.take(gift);
  line.giveBack(gift);
  expect((gift.slot, gift.at), (null, at));
  expect(line.count, 10);
});
```

- [x] **Step 2:** `flutter test test/warehouse_test.dart`. Oczekiwane: FAIL, brak `BeltLine`.
- [x] **Step 3: Zaimplementuj `Gift` i `BeltLine`.** `take` i `giveBack` przydzielają najniższe wolne miejsce, jeśli prezent go nie ma, a strefa nie jest pełna. Pełna strefa wstrzymuje przesuw i wypuszczanie prezentów. Trzymany prezent nie jedzie. Nowy prezent pojawia się co `gap` przesuwu, licząc od `first`.
- [x] **Step 4:** `flutter test test/warehouse_test.dart`. Oczekiwane: PASS.

---

### Task 2: Grywalny poziom

**Files:**
- Modify: `lib/warehouse.dart`, `lib/levels.dart` (`[WarehouseLevel.new]` na końcu `levels`)
- Test: `test/game_test.dart`

**Interfaces:**
- Consumes: `BeltLine`, `Gift` z Zadania 1; `Item`, `TapPic`, `tickButton`, `lampLit(LampMode.blink, 0, t)`, `Level`.
- Produces:
```dart
Painter machine(Color color, {bool lit = false}); // 180 x 180

class GiftPic extends Item { final BeltLine line; final Gift gift; }

class SantaSleigh extends PositionComponent {
  static const biggest = 15;
  final load = <Color>[];
  bool get home;
  void put(Color color);
  void send(void Function() onReturned);
}

class WarehouseLevel extends Level {
  static const sleighArea = Rect.fromLTRB(1010, 300, 1580, 720);
  final List<BeltLine> lines;   // first: 40, 150, 260
  final gifts = <GiftPic>[];
  late final SantaSleigh sleigh;
  late final TapPic sendButton;
  TapPic? tick;
}
```

- [x] **Step 1: Testy.** W teście liczby plansz lista kończy się teraz `10, 1, 1`. Dodaj:

```dart
Future<WarehouseLevel> warehouse(WidgetTester tester, [double wait = 10]) async {
  await start(tester);
  final level = await open(tester, 15) as WarehouseLevel;
  await run(tester, wait);
  return level;
}
final onSleigh = Vector2(1290, 560);
GiftPic lying(WarehouseLevel level) =>
    level.gifts.firstWhere((g) => g.gift.slot != null && !g.gift.held);

testWidgets('a missed gift returns, a delivered one makes the sleigh grow', (tester) async {
  final level = await warehouse(tester);
  final gift = lying(level);
  final place = gift.position.clone();
  final small = level.sleigh.scale.x;
  await drag(tester, place, Vector2(1000, 850));
  expect(gift.position.distanceTo(place), lessThan(1));
  await drag(tester, place, onSleigh);
  expect(level.sleigh.load, [gift.line.color]);
  expect(level.gifts, isNot(contains(gift)));
  await run(tester, .5);
  expect(level.sleigh.scale.x, greaterThan(small));
});

testWidgets('the finger takes the nearest gift', (tester) async {
  final level = await warehouse(tester, 40);
  for (final gift in level.gifts.where((g) => g.gift.slot != null).toList()) {
    final finger = await tester.startGesture(screen(gift.position));
    expect(level.gifts.where((g) => g.gift.held), [gift]);
    await finger.up();
    await run(tester, .5);
  }
});

testWidgets('Santa leaves once, comes back empty and brings the tick', (tester) async {
  final level = await warehouse(tester);
  final small = level.sleigh.scale.x;
  await tester.tapAt(screen(level.sendButton.position));
  expect(level.sleigh.home, isTrue); // puste sanie nie lecą
  await drag(tester, lying(level).position.clone(), onSleigh);
  final held = lying(level);
  final place = held.position.clone();
  final finger = await tester.startGesture(screen(place), pointer: 31);
  await finger.moveTo(screen(onSleigh));
  final send = screen(level.sendButton.position);
  await tester.tapAt(send, pointer: 32);
  await tester.tapAt(send, pointer: 33);
  expect(level.sleigh.home, isFalse);
  await finger.up();
  await run(tester, .5);
  expect(held.position.distanceTo(place), lessThan(1));
  expect(level.tick, isNull);
  final view = game.camera.visibleWorldRect;
  var away = 0.0;
  for (var t = 0.0; !level.sleigh.home && t < 10; t += .05) {
    await run(tester, .05);
    if (!view.overlaps(level.sleigh.toAbsoluteRect())) away += .05;
  }
  expect(away, inInclusiveRange(2, 3.5));
  expect(level.sleigh.home, isTrue);
  expect(level.sleigh.load, isEmpty);
  expect(level.sleigh.scale.x, closeTo(small, .01));
  expect(level.tick, isNotNull);
  await run(tester, 5);
  expect(level.done, isFalse);
  expect(level.sleigh.home, isTrue);
});

testWidgets('two fingers can carry two gifts', (tester) async {
  final level = await warehouse(tester, 15);
  final [a, b, ...] = level.gifts.where((g) => g.gift.slot != null).toList();
  final one = await tester.startGesture(screen(a.position), pointer: 41);
  final two = await tester.startGesture(screen(b.position), pointer: 42);
  await one.moveTo(screen(onSleigh));
  await two.moveTo(screen(onSleigh));
  await one.up();
  await two.up();
  expect(level.sleigh.load, hasLength(2));
});

testWidgets('a big sleigh still takes gifts but stops growing', (tester) async {
  final level = await warehouse(tester);
  for (var i = 0; i < 15; i++) {
    level.sleigh.put(red);
  }
  await run(tester, 1);
  final big = level.sleigh.scale.x;
  expect(big, closeTo(1, .01));
  await drag(tester, lying(level).position.clone(), onSleigh);
  await run(tester, 1);
  expect(level.sleigh.load, hasLength(16));
  expect(level.sleigh.scale.x, big);
});
```

- [x] **Step 2:** `flutter test test/game_test.dart`. Oczekiwane: FAIL, brak `WarehouseLevel`.
- [x] **Step 3: Linie i prezenty.**
  - Narysuj maszyny, taśmy z paskami przesuwanymi według `moved` i strefy z białą linią. Lampka przy `warning` mruga według `lampLit`, poza tym jest zgaszona.
  - `GiftPic` łapie palec tylko wtedy, gdy jest najbliżej spośród prezentów, których pole zawiera dotknięty punkt. Trzymane prezenty też się liczą, żeby drugi palec na trzymanym prezencie nic nie robił.
  - Na taśmie prezent podąża za `gift.at`, chyba że trwa na nim animacja. Spada łukiem przez 0,45 s i odbija się o 18. Dolny rząd strefy leży przed górnym.
- [x] **Step 4: Upuszczanie i sanie.**
  - Upuszczenie w `sleighArea`, gdy `sleigh.home` i poziom trwa: `deliver`, `put`, dźwięk `chime`. W innym razie `giveBack`, `settle` na miejsce i `boop`.
  - Skala sań to `.5 + .5 * min(load.length, 15) / 15`, osiągana płynnie w ok. 0,3 s. Punkt zaczepienia jest na dole, na środku. Widać najwyżej 15 prezentów, w rzędach po 4 obok Mikołaja, za burtą sań.
  - Lot: 1,5 s w prawo i w górę, aż całe sanie znikną także na szerokim ekranie (`visibleWorldRect`), 2,5 s przerwy, 1,5 s zniżania z góry. Prezenty i rozmiar zerują się poza ekranem.
- [x] **Step 5: Przyciski i podpowiedzi.**
  - Przycisk wysyłania ma obrazek sań ze strzałką w górę. Puste sanie tylko podskakują (`pop`), w locie i po końcu poziomu nic się nie dzieje, a start gra `chime`.
  - ✓ to `tickButton(finish, 1420, 790)`, dodawany raz, po pierwszym powrocie.
  - `nextHint()`: gdy jest ✓, wskazuje ✓. W locie `null`. Przy mniej niż 3 prezentach w saniach wskazuje leżący prezent i sanie, a gdy żaden nie leży, `null`. Potem wskazuje przycisk wysyłania. `firstHint` wynosi 3, bo wtedy leży już pierwszy prezent.
- [x] **Step 6:** `flutter test`. Oczekiwane: PASS, także wspólne testy podpowiedzi i wielkości pól dla `level 16`.

---

### Task 3: Tło magazynu i elfy

**Files:**
- Create: `lib/warehouse_scenery.dart`
- Modify: `lib/warehouse.dart` (`build()` dodaje oba komponenty)
- Test: `test/game_test.dart`

**Interfaces:**
- Produces: `class WarehouseRoom extends Component` (priorytet -3) i `class WalkingElves extends Component` (priorytet -2) z `List<({double x, bool carries})> get elves`.

- [x] **Step 1: Test**

```dart
testWidgets('five elves walk both ways, two with gifts', (tester) async {
  final level = await warehouse(tester, 0);
  final walk = level.children.whereType<WalkingElves>().single;
  final before = walk.elves;
  await run(tester, .5);
  final steps = [for (var i = 0; i < 5; i++) walk.elves[i].x - before[i].x];
  expect(before, hasLength(5));
  expect(before.where((e) => e.carries), hasLength(2));
  expect(steps, everyElement(isNot(0)));
  expect(steps.any((s) => s > 0) && steps.any((s) => s < 0), isTrue);
});
```

- [x] **Step 2:** `flutter test test/game_test.dart --plain-name 'five elves'`. Oczekiwane: FAIL.
- [x] **Step 3: Zaimplementuj tło.**
  - `WarehouseRoom`: ściana do y = 150, niżej podłoga, na ścianie półki (`shelf`) i okna z nocnym niebem. Wypełnia cały `visibleWorldRect`, zasłania śnieg i jest rysowany raz przez `cached`.
  - `WalkingElves`: 5 elfów (`elfIn` w różnych kolorach, skala ok. .36) chodzi na wysokości y = 95-120, lekko się kołysząc. Startują w różnych miejscach, a po zejściu z ekranu wracają z drugiej strony. Dwa niosą `present(yellow)`. Nie są `Touchable`.
- [x] **Step 4:** `flutter test`. Oczekiwane: PASS.

---

### Task 4: Mapa, dokumentacja i sprawdzenie na ekranie

**Files:**
- Modify: `lib/game.dart` (`MapScene`), `tool/render_boards_test.dart`, `README.md`, `docs/superpowers/specs/2026-12-23-swiateczna-przygoda-design.md`
- Test: `test/game_test.dart`

**Interfaces:**
- Consumes: `machine(Color)` z Zadania 2 jako ikona poziomu.

- [x] **Step 1: Testy.** W teście pojawiania się ikon zmień `take(15)` na `take(16)`. W teście niewidocznych ikon dotykaj ostatniej ikony, (1087, 730), a w teście Mikołaja nad ikoną użyj x = 631 zamiast 730. Dodaj:

```dart
testWidgets('map icons do not overlap each other or the speaker', (tester) async {
  await start(tester);
  await run(tester, 1);
  final pics = game.scene!.children.whereType<TapPic>().toList();
  expect(pics, hasLength(17));
  final areas = [
    for (final p in pics)
      Rect.fromCenter(center: p.position.toOffset(), width: p.size.x, height: p.size.y),
  ];
  for (final (i, a) in areas.indexed) {
    expect(a.width, greaterThanOrEqualTo(minTouch));
    for (final b in areas.skip(i + 1)) {
      expect(a.overlaps(b), isFalse);
    }
  }
});
```

- [x] **Step 2:** `flutter test test/game_test.dart --plain-name 'map icons'`. Oczekiwane: FAIL, jest 16 elementów zamiast 17.
- [x] **Step 3: Zmień mapę.** Dodaj ikonę z maszyną, `k: .85`, x = 175 + 228 · kolumna, y = 170 + 280 · rząd, po 6 w rzędzie. Ostatni rząd z 4 ikonami jest wyśrodkowany, czyli przesunięty o 228.
- [x] **Step 4: Dokumentacja.** README: 16 poziomów. Główny projekt: opis poziomu 16 z odnośnikiem do jego projektu, obok opisu poziomu 15.
- [x] **Step 5: Zrzuty.** Dodaj indeks 15 do listy w `tool/render_boards_test.dart`. Po niej zapisz `16-full`: poziom po 90 s z 15 prezentami dodanymi przez `sleigh.put`. Uruchom `flutter test tool/render_boards_test.dart`.
- [x] **Step 6: Obejrzyj** `map`, `16-1` i `16-full` w `build/boards` dla tabletu i telefonu. Prezenty mieszczą się w białych liniach, największe sanie nie zasłaniają stref ani przycisków, przycisk domu nie zasłania maszyny. Popraw układ, jeśli coś się nie zgadza.
- [x] **Step 7:** `flutter test`, `flutter analyze`, potem `flutter build apk --release`. Oczekiwane: wszystko bez błędów i nowy plik `build/app/outputs/flutter-apk/app-release.apk`.
