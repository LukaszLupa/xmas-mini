# Poziom 16: Magazyn Mikołaja

Status: zaakceptowany przez użytkownika 2026-12-23.
Rozszerza `2026-12-23-swiateczna-przygoda-design.md`; tamte zasady (brak przegranej, czasu
i czytania, cele min. 2 cm, dotknięcie i przeciągnięcie) nadal obowiązują.

## Cel
Dziecko w wieku 2-4 lat przenosi prezenty z trzech taśm do sań Mikołaja, patrzy, jak sanie rosną,
i obserwuje odlot Mikołaja po załadowaniu 45. prezentu. Bawi się tak długo, jak chce.

## Ustalenia użytkownika
- 3 linie: niebieska, czerwona i zielona. Każda ma jedną taśmę z prezentami w swoim kolorze.
- Taśmy są po lewej stronie, sanie po prawej.
- Każda taśma wychodzi z maszyny z lampką awaryjną.
- Na końcu taśmy prezenty spadają na ziemię, do strefy otoczonej białą linią. Strefa mieści 10 prezentów.
- Lampka mruga, gdy w strefie jest już 5 prezentów.
- Sanie rosną przez pierwsze 15 prezentów.
- Po każdych 45 prezentach Mikołaj automatycznie odlatuje i wraca z pustymi saniami.
- W tle jest magazyn z chodzącymi elfami (NPC). Niektóre niosą prezenty.
- Zielony ✓ pojawia się po pierwszym powrocie sań. Dziecko samo kończy poziom.
- Prezenty spadają na stałe miejsca w strefie, bez silnika fizyki.

## Ekran
```
[dom]   półki i okna magazynu, chodzące elfy

[maszyna 💡]══ niebieska ══▶ ┌ 10 miejsc ┐
[maszyna 💡]══ czerwona ═══▶ ┌ 10 miejsc ┐      🎅 sanie
[maszyna 💡]══ zielona ════▶ ┌ 10 miejsc ┐
                                                      [✓]
```

## Zasady (propozycje wykonawcy)
**Taśma**
- Na starcie na każdej taśmie widać już prezent. Kolejne wyjeżdżają co ok. 7 s, na każdej linii w innym momencie.
- Pełna strefa zatrzymuje swoją taśmę i maszynę. Ruszają, gdy zwolni się miejsce. Pozostałe linie działają dalej.

**Strefa**
- 10 miejsc tworzy lekko nierówną stertę. Prezent spada łukiem, raz się odbija i zajmuje wolne miejsce.
- Spadający prezent od razu liczy się do strefy, więc nigdy nie ma w niej więcej niż 10.
- Lampka mruga od 5 do 10 prezentów i gaśnie, gdy jest ich mniej. Mruga najwyżej raz na sekundę i bez dźwięku.

**Przenoszenie**
- Prezent można wziąć z taśmy albo ze strefy. Palec chwyta ten, który jest najbliżej.
- Prezent wzięty ze strefy zwalnia miejsce dopiero po trafieniu do sań. Po chybieniu wraca na to miejsce.
- Prezent wzięty z taśmy rezerwuje miejsce w strefie i po chybieniu tam trafia. Gdy strefa jest pełna,
  taśma stoi, a prezent wraca na taśmę.
- Sanie przyjmują każdy kolor. Podczas lotu niczego nie przyjmują, a upuszczony prezent wraca.

**Sanie**
- Rosną płynnie przez pierwsze 15 prezentów, potem zostają największe, żeby zmieścić się na ekranie.
  Kolejne prezenty nadal można dokładać.
- Prezenty widać w saniach w kolorach, w jakich zostały włożone; powyżej 15 sterta już się nie zmienia.
- Przyjęcie 45. prezentu natychmiast rozpoczyna lot. Nie ma przycisku wysyłania.
- Sanie wylatują w prawo i w górę. Po ok. 2,5 s poza ekranem wracają puste i w początkowym rozmiarze.
- W czasie lotu taśmy działają dalej.

**Zakończenie i podpowiedzi**
- ✓ pojawia się po pierwszym powrocie sań i zostaje. Kończy poziom konfetti, gwiazdką i powrotem na mapę.
- Rączka wskazuje przeciąganie prezentów do sań aż do pierwszego odlotu. Po powrocie wskazuje ✓.

**Elfy**
- 5 elfów chodzi w tle w obie strony, 2 z nich niosą prezenty. Nie reagują na dotyk i nie zasłaniają gry.
- Niosą żółte prezenty, żeby dziecko nie próbowało ich zabrać do sań.

## Zmiany w grze
- `lib/warehouse.dart`: nowy poziom. Zasady jednej linii są osobno od rysowania, jak `Railway` w `lib/railway.dart`.
- `lib/levels.dart`: poziom dodany na końcu listy, więc zapisane gwiazdki pozostają ważne.
- `lib/game.dart`: ikona poziomu i mapa 6 + 6 + 4 z nieco mniejszymi ikonami (cel nadal min. 2 cm).
  Ikony nie mogą zachodzić na przycisk dźwięku.
- Bez zmian: rysunki Mikołaja, sań, elfów i prezentów, rączka, przycisk ✓, dźwięki i zależności.
- README, główny projekt gry, testy mapy i liczby plansz oraz `tool/render_boards_test.dart`.

## Podejścia
| Opcja | Kompromis |
|---|---|
| **Stałe miejsca w strefie (wybrane przez użytkownika)** | Prezenty nie wypadają i łatwo je złapać, zasady da się prosto przetestować. Sterta jest mniej naturalna. |
| Fizyka (`flame_forge2d`) | Naturalne zderzenia, ale nowa zależność, większe obciążenie i ryzyko zakleszczenia lub zasłonięcia prezentów. |
| Same `Item` i `Spot` bez zmian | Najmniej kodu, ale zakładają stałą liczbę nieruchomych prezentów. |

## Poza zakresem
Sortowanie kolorów, punkty, licznik prezentów, przyspieszanie taśm, zapisywanie stanu magazynu, nowe dźwięki.

## Sprawdzenie
- Testy zasad: strefa nigdy nie przekracza 10, pełna zatrzymuje tylko swoją taśmę, lampka mruga od 5.
- Testy gry: chybiony prezent wraca, sanie rosną i odlatują po każdej partii 45 prezentów, po powrocie są puste i małe, ✓ pojawia się dopiero po powrocie,
  poziom da się przejść według podpowiedzi.
- Zrzuty na tablecie i telefonie: początek, 3 pełne strefy z największymi saniami oraz mapa z 16 ikonami.

## Decyzje wykonawcy
Dokładne położenie i rozmiary elementów, wygląd maszyn, tempo taśm po obejrzeniu na ekranie.
