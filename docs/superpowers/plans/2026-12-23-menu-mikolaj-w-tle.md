# Mikołaj w tle i mniejsze ikonki w menu: plan wdrożenia

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Lot Mikołaja jest wstawką za ikonkami, a ikonki w menu są lekko mniejsze.

**Architecture:** Dwie zmiany stałych: priorytet `SantaFlight` i skala ikonek w `_showPage`. Bez nowych plików i komponentów.

**Tech Stack:** Flutter, Flame, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-23-animacje-menu-design.md` (punkt o Mikołaju zmienia się w zadaniu 1).

## Global Constraints

- Mikołaj leci za ikonkami, strzałkami i przyciskami dźwięku, ale przed choinkami i łańcuchami.
- Trasa, czas lotu, przerwy i rozmiar sań bez zmian.
- Skala ikonek: `1.2` → `1.05` (ok. 12% mniej). Środki ikonek, strzałki i przyciski dźwięku bez zmian.
- Projekt nie jest repozytorium git: bez kroków commit.

## Review Focus

Sprawdzone, brak przypadków bez testu poza oceną wzrokową (zadanie 3).

---

### Task 1: Mikołaj za ikonkami

**Files:**
- Modify: `lib/festive.dart:107` (`SantaFlight`)
- Modify: `docs/superpowers/specs/2026-12-23-animacje-menu-design.md`
- Test: `test/game_test.dart` (obok „Santa does not block the icon under him”)

- [ ] **Step 1: Napisz test**

```dart
testWidgets('Santa flies behind the icons, in front of the scenery', (tester) async {
  await start(tester);
  final menu = game.scene!.children;
  final santa = menu.whereType<SantaFlight>().single;
  for (final button in menu.whereType<TapPic>()) {
    expect(santa.priority, lessThan(button.priority));
  }
  expect(santa.priority, greaterThan(menu.whereType<Trees>().single.priority));
});
```

- [ ] **Step 2:** `flutter test test/game_test.dart --plain-name "Santa flies behind"`. Oczekiwane: FAIL (50 nie jest mniejsze od 0).
- [ ] **Step 3:** W `SantaFlight()` zmień `super(priority: 50)` na `super(priority: -1)`. Ten sam priorytet co `Garlands`; o kolejności decyduje dodanie po nich (`lib/game.dart:243`), więc sanie są nad łańcuchami.
- [ ] **Step 4:** W specu: „przed ikonkami, bez blokowania dotyku” → „za ikonkami (to wstawka, nie główny element)”. Usuń zdanie „Mikołaj leci przed ikonkami, bo za nimi byłby prawie niewidoczny.”
- [ ] **Step 5:** Uruchom test z kroku 2. Oczekiwane: PASS.

### Task 2: Mniejsze ikonki

**Files:**
- Modify: `lib/game.dart`, `_showPage`, `TapPic` poziomu (`k: 1.2`)
- Test: `test/game_test.dart`

- [ ] **Step 1: Napisz test**

```dart
testWidgets('the level icons are 252 wide', (tester) async {
  await start(tester);
  final icons = game.scene!.children.whereType<TapPic>().where((b) => b.size.x > 200);
  expect(icons, hasLength(8));
  for (final icon in icons) {
    expect(icon.size.x, closeTo(252, .01));
  }
});
```

- [ ] **Step 2:** `flutter test test/game_test.dart --plain-name "level icons are 252"`. Oczekiwane: FAIL (288).
- [ ] **Step 3:** Zmień `k: 1.2` na `k: 1.05`. Numer, gwiazdka i pole dotyku skalują się razem z ikonką.
- [ ] **Step 4:** Uruchom test z kroku 2. Oczekiwane: PASS.

### Task 3: Weryfikacja i wydanie

- [ ] **Step 1:** `flutter analyze` (bez uwag) i `flutter test` (wszystko PASS).
- [ ] **Step 2:** `flutter run` na urządzeniu. Obie strony menu: Mikołaja widać między ikonkami i nad górnym rzędem, ikonki są lekko mniejsze. Jeśli rozmiar nie pasuje, popraw `k` i liczbę w teście.
- [ ] **Step 3:** `flutter build apk --release` i instalacja na tablecie/telefonie.
