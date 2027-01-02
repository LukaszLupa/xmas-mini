# Magazyn Mikołaja: odlot po 16 prezentach Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mikołaj odlatuje po 16. prezencie, a w saniach widać wszystkie 16 w kolorach włożonych przez dziecko.

**Architecture:** Dwie stałe (`packagesPerTrip = 45`, `SantaSleigh.biggest = 15`) zastępuje jedna, `WarehouseLevel.packagesPerTrip = 16`. Układ sterty po 4 w rzędzie, lot i kolory zostają.

**Tech Stack:** Flutter, Flame, `flutter_test`.

**Spec:** `docs/superpowers/specs/2027-01-02-magazyn-16-prezentow-design.md`

## Global Constraints

- 16. prezent od razu rozpoczyna lot, bez przycisku.
- W saniach wszystkie 16, układ 4 × 4, w kolejności i kolorach wkładania.
- Sanie rosną przez 16 prezentów do tego samego największego rozmiaru (skala 0.5 → 1).
- Bez zmian: lot, powrót pustych sań, ✓, podpowiedzi, taśmy, strefy. Bez nowych rysunków, dźwięków i zależności.
- Nie dołączać do commita niezatwierdzonych zmian w `android/`.

## Review Focus

- Dwa palce niosą 16. i 17. prezent: lot rusza raz, drugi prezent wraca (pokrywa test „Santa leaves once…”).
- Drugi kurs: sanie znów liczą od zera (pokrywa test „each batch of 16”).
- 16. prezent jest widoczny w chwili startu: ładunek znika dopiero poza ekranem (oględziny w kroku 5).

---

### Task 1: 16 prezentów na kurs

**Files:**
- Modify: `lib/warehouse.dart` (`WarehouseLevel`, `SantaSleigh`)
- Modify: `test/game_test.dart`, `tool/render_boards_test.dart`
- Modify: `docs/superpowers/specs/2026-12-23-magazyn-mikolaja-design.md`

**Interfaces:**
- Produces: `WarehouseLevel.packagesPerTrip == 16`; `SantaSleigh.biggest` przestaje istnieć.

- [ ] **Step 1: Zmienić testy w `test/game_test.dart`**

  - `load44` → `load15`, pętla `i < 15`; zaktualizować wywołania.
  - „Santa leaves once…”: `hasLength(44)` → `hasLength(15)`, `hasLength(45)` → `hasLength(16)`.
  - Dodać test kolorów:

    ```dart
    testWidgets('the sleigh keeps the colours in the order of adding', (
      tester,
    ) async {
      final level = await warehouse(tester, 10);
      for (final color in [green, blue, red]) {
        final gift = level.gifts.firstWhere(
          (g) => g.gift.slot != null && g.line.color == color,
        );
        await drag(tester, gift.position.clone(), onSleigh);
      }
      expect(level.sleigh.load, [green, blue, red]);
    });
    ```

  - Usunąć test „a big sleigh still takes gifts but stops growing”.
  - Dodać test wzrostu:

    ```dart
    testWidgets('the sleigh grows up to the sixteenth gift', (tester) async {
      final level = await warehouse(tester);
      load15(level);
      await run(tester, 1);
      expect(level.sleigh.scale.x, closeTo(.5 + .5 * 15 / 16, .01));
      await drag(tester, lying(level).position.clone(), onSleigh);
      await run(tester, .5);
      expect(level.sleigh.scale.x, closeTo(1, .01));
    });
    ```

  - „each batch of 45” → „each batch of 16”; oczekiwany czas lotu `closeTo(5.5, .3)` bez zmian.
  - W teście przejścia po podpowiedziach: komentarz `// Three belts produce 16 gifts in about 35 seconds.`, `maxMoves` dla magazynu `120`.

- [ ] **Step 2: Sprawdzić, że testy nie przechodzą**

  Run: `flutter test test/game_test.dart`
  Expected: FAIL w testach magazynu (sanie nie odlatują po 16.).

- [ ] **Step 3: Zmienić `lib/warehouse.dart`**

  - `static const packagesPerTrip = 16;`
  - Usunąć `SantaSleigh.biggest`.
  - `double get _wanted => .5 + .5 * load.length / WarehouseLevel.packagesPerTrip;`
  - Pętla rysowania: `for (var i = load.length - 1; i >= 0; i--)`.
  - Usunąć `min(...)` tylko w tych dwóch miejscach; `min` w `update` i `import 'dart:math'` zostają.

  `load` nie przekroczy 16: 16. prezent ustawia `home == false`, a `drop` wtedy nic nie przyjmuje.

- [ ] **Step 4: Uruchomić testy i analizę**

  Run: `flutter test && flutter analyze`
  Expected: wszystkie testy PASS, `No issues found!`

- [ ] **Step 5: Obejrzeć sanie**

  W `tool/render_boards_test.dart` zmienić `i < 15` na `i < 16` (samo `put` nie wysyła sań). Komentarz: `// Still level 16: three full zones and a full sleigh.`

  Run: `flutter test tool/render_boards_test.dart`
  Expected: w `build/boards/tablet-16-full.png` i `phone-16-full.png` widać 16 prezentów (4 rzędy po 4), sterta mieści się na ekranie i nie zasłania twarzy Mikołaja bardziej niż dziś. Jeśli zasłania, zgłosić użytkownikowi, nie zmieniać układu samodzielnie.

- [ ] **Step 6: Zaktualizować opis poziomu**

  W `docs/superpowers/specs/2026-12-23-magazyn-mikolaja-design.md` wszystkie „45” → „16”, „pierwsze 15 prezentów” → „16 prezentów”, usunąć zdania o dokładaniu prezentów po 15. i niezmiennej stercie.

- [ ] **Step 7: Commit (tylko jeśli użytkownik o to poprosi)**

  ```bash
  git add lib/warehouse.dart test/game_test.dart tool/render_boards_test.dart docs/superpowers
  git commit -m "Magazyn: odlot sań po 16 prezentach"
  ```
