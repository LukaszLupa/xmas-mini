# Sanie (poziom 9): losowy rebus, żaden prezent na śniegu, lejce: plan wdrożenia

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Na poziomie 9 (`SleighPattern`) rząd prezentów u góry jest za każdym razem inny, ale dalej tworzy wzór do dokończenia; po ukończeniu wszystkie prezenty odlatują saniami; renifer jest połączony z saniami lejcami.

**Architecture:** Czysta funkcja `sleighPuzzle(Random)` losuje wzór i kolory, a `SleighPattern` tylko je rysuje. W `celebrate` niewykorzystane prezenty z zasobnika zamieniają się w zwykłe `Pic` i lecą razem z resztą. Lejce to jeden `Pic` w drużynie `_team`, więc odlatuje razem z saniami.

**Tech Stack:** Flutter, Flame, `flutter_test`. Bez nowych zależności.

**Spec:** osobnego speca nie ma. Wymagania od użytkownika (2027-01-02):
1. Prezenty u góry pojawiają się w losowej kolejności i zachowują rebus związany z kolejnością prezentów.
2. Żaden prezent nie zostaje na śniegu.
3. Lejce między reniferem a saniami.

## Global Constraints
- Dzieci 2-4 lat: bez napisów. Rząd ma 6 pól: 4 prezenty widać, 2 ostatnie to dziury do uzupełnienia (tak jak teraz).
- W zasobniku są 3 prezenty: 2 pasujące do dziur i 1 zmyłka. Dwie dziury mają zawsze **różne** kolory, bo każdy prezent w zasobniku jest pojedynczy.
- Kolory tylko z `art.dart`: `red`, `blue`, `yellow`, `green`.
- Bez nowych dźwięków i bez zapisu stanu; inne poziomy działają bez zmian (dotyczy to też przeciągania ozdób po ✓ na poziomie 2, więc **nie** blokujemy dotyku globalnie w `game.dart`).

## Review Focus
- Dziecko trzyma zmyłkę drugim palcem w chwili ukończenia: po puszczeniu prezent i tak odlatuje (Zadanie 2, test „held leftover”).
- Dotknięcie zmyłki w trakcie odlotu: nic się nie dzieje, prezent nie wraca do zasobnika (Zadanie 2).
- Zły prezent upuszczony w dziurę: wraca do zasobnika jak dotąd, a po ukończeniu też odlatuje (Zadanie 2).
- Wzór o okresie 3 (`ABCA`): zmyłka musi mieć czwarty kolor, inny niż wszystkie w rzędzie (Zadanie 1).
- Dymek podpowiedzi (`nextHint`) po losowaniu: dalej prowadzi do końca. Pokrywa to istniejący test „level 9 … can be finished by following the hints” (Zadanie 1).

## Decyzje wykonawcze
- Wzory (indeksy kolorów, 6 pól): `ABABAB`, `ABCABC`, `AABAAB`. Wzorów z dwiema takimi samymi dziurami (np. `ABBABB`, `AABBAA`) nie używamy.
- Tak rozumiem „losową kolejność”: losowy wzór i losowe kolory przy każdym wejściu na poziom, a nie animowane pojawianie się prezentów po kolei. Jeśli miało chodzić o animację, to jest osobna, mała zmiana.

---

### Task 1: losowy rebus

**Files:**
- Modify: `lib/levels.dart` (`SleighPattern.build`, nowa funkcja najwyższego poziomu `sleighPuzzle`)
- Test: `test/game_test.dart`

**Interfaces:**
- Produces: `({List<Color> row, List<Color> tray}) sleighPuzzle(Random random)` w `lib/levels.dart`. `row` ma 6 kolorów (indeksy 4 i 5 to dziury), `tray` ma 3 kolory w losowej kolejności.
- Produces: `SleighPattern([Random? random])`. `levels` dalej używa `SleighPattern.new`, a domyślnie jest `Random()`.

- [ ] **Step 1: Napisz test, który nie przejdzie**

```dart
test('the sleigh row is a random pattern with two different holes', () {
  final rows = <String>{};
  for (var seed = 0; seed < 1000; seed++) {
    final (:row, :tray) = sleighPuzzle(Random(seed));
    expect(row, hasLength(6));
    expect(tray, hasLength(3));
    final period = row[1] == row[0] || row[2] != row[0] ? 3 : 2;
    for (var i = period; i < 6; i++) {
      expect(row[i], row[i - period], reason: 'seed $seed');
    }
    expect(row[4], isNot(row[5]), reason: 'seed $seed');
    expect(tray, containsAll([row[4], row[5]]));
    expect(row, isNot(contains(tray.firstWhere((c) => c != row[4] && c != row[5]))));
    expect({red, blue, yellow, green}, containsAll(row));
    rows.add(row.join());
  }
  expect(rows.length, greaterThan(10));
});
```

- [ ] **Step 2: Uruchom i sprawdź, że test nie przechodzi**

Run: `flutter test test/game_test.dart --plain-name "sleigh row"`
Expected: FAIL, bo `sleighPuzzle` nie jest zdefiniowane.

- [ ] **Step 3: Zaimplementuj `sleighPuzzle` i użyj go w `SleighPattern.build`**

Algorytm: potasuj `[red, blue, yellow, green]`, wylosuj jeden z trzech wzorów z „Decyzji wykonawczych”, `row = wzór.map((i) => kolory[i])`, zmyłka to pierwszy kolor z tasowania, którego nie ma w `row`, a `tray = [row[4], row[5], zmyłka]..shuffle(random)`. W `build` zamiast stałych `pattern` i `choices` weź wynik `sleighPuzzle(_random)`. Pozycje, rozmiary i klucze `Spot` zostają bez zmian.

- [ ] **Step 4: Uruchom testy poziomu**

Run: `flutter test test/game_test.dart --plain-name "sleigh row" && flutter test test/game_test.dart --plain-name "level 9"`
Expected: PASS (także „level 9, board 1 can be finished by following the hints” na wszystkich rozmiarach).

- [ ] **Step 5: Commit**

```bash
git add lib/levels.dart test/game_test.dart
git commit -m "Sanie: losowy wzór prezentów u góry"
```

---

### Task 2: żaden prezent nie zostaje na śniegu

**Files:**
- Modify: `lib/levels.dart` (`SleighPattern.celebrate`)
- Test: `test/game_test.dart`

**Interfaces:**
- Consumes: `Pic(painter, w, h, x:, y:, k:)` oraz `Item.painter`, `Item.k` z `lib/pieces.dart`.

- [ ] **Step 1: Napisz test, który nie przejdzie**

```dart
testWidgets('no present stays on the snow, even a held leftover', (tester) async {
  await start(tester);
  final level = await open(tester, 8);
  final leftover = level.items.firstWhere(
    (i) => !level.spots.any((s) => s.key == i.itemKey),
  );
  final finger = await tester.startGesture(screen(leftover.home), pointer: 21);
  while (!level.done) {
    await follow(tester, level.nextHint()!);
  }
  await finger.moveTo(screen(Vector2(800, 700)));
  await finger.up();
  await run(tester, 4.5);
  final presents = level.descendants().whereType<Pic>().where(
    (p) => level.items.any((i) => identical(i.painter, p.painter)),
  );
  for (final p in presents.where((p) => p.isMounted)) {
    expect(p.position.x > 1600 || p.position.y < 0, isTrue);
  }
  await tester.tapAt(screen(leftover.home));
  expect(leftover.isMounted, isFalse);
});
```

- [ ] **Step 2: Uruchom i sprawdź, że test nie przechodzi**

Run: `flutter test test/game_test.dart --plain-name "no present stays"`
Expected: FAIL, bo zmyłka leży w zasobniku (`y = 780`).

- [ ] **Step 3: W `celebrate` każdy prezent bez `spot` zamień na lecącą kopię**

Dla każdego `item` z `items.where((i) => i.spot == null)`: `item.removeFromParent()`, a na jego miejsce `add(Pic(item.painter, item.size.x / item.k, item.size.y / item.k, x: item.x, y: item.y, k: item.k)..scale = item.scale.clone())`. Kopie dołącz do listy, która już leci (`[..._row, ...placedItems, ...kopie]`). Kopia to `Pic`, nie `Item`, więc nie da się jej złapać. Usunięcie trzymanego `Item` sprawia, że jego `up()` trafia w odłączony komponent, i to jest nieszkodliwe. Jednolinijkowy komentarz w kodzie: po co kopia (nie da się jej złapać ani upuścić z powrotem na śnieg).

- [ ] **Step 4: Uruchom testy**

Run: `flutter test test/game_test.dart --plain-name "no present stays" && flutter test test/game_test.dart --plain-name "level 9"`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/levels.dart test/game_test.dart
git commit -m "Sanie: niewykorzystane prezenty też odlatują saniami"
```

---

### Task 3: lejce

**Files:**
- Modify: `lib/levels.dart` (`SleighPattern.build`)
- Modify: `tool/render_boards_test.dart` (dodaj `8` do listy `[1, 9, 10, …]`, żeby był zrzut planszy 9)

**Interfaces:**
- Consumes: `stroke(Color, double)`, `ink`, `brown` z `lib/art.dart`.

- [ ] **Step 1: Dodaj lejce do `_team` między saniami a reniferem**

`Pic((c) { … }, 260, 120, x: 905, y: 500)`, wstawiony na liście `_team` po saniach i przed reniferem (ten sam priorytet 0 co renifer, więc renifer rysuje się na nich). Painter rysuje dwie linie z lekkim zwisem: od przodu sań (lokalnie `(-115, -38)` i `(-115, -20)`, świat ≈ `(790, 462)` i `(790, 480)`) przez punkt kontrolny `(0, 20)` do obroży renifera (lokalnie `(115, 35)`, świat ≈ `(1020, 535)`). Każdą linię rysuj najpierw `stroke(ink, 14)`, a na niej `stroke(brown, 7)`, w tym samym stylu co poroże. Końce dopasuj na zrzucie z kroku 2, jeśli nie trafiają w sanie i obrożę.

- [ ] **Step 2: Wyrenderuj planszę i obejrzyj ją**

Run: `flutter test tool/render_boards_test.dart`
Expected: `build/boards/tablet-9-1.png` i `phone-9-1.png` pokazują lejce od przodu sań do zielonej obroży renifera, nie zasłaniają prezentów ani dziur.

- [ ] **Step 3: Pełny zestaw testów**

Run: `flutter test`
Expected: PASS (w tym `scene_art_test.dart`).

- [ ] **Step 4: Commit**

```bash
git add lib/levels.dart tool/render_boards_test.dart
git commit -m "Sanie: lejce między reniferem a saniami"
```
