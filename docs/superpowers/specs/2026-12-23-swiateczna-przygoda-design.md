# Świąteczna Przygoda: projekt gry

Status: koncept zaakceptowany 2026-12-23 (wersja 2, z silnikiem zmienionym na Flutter + Flame).

## Cel
Gra-łamigłówka 2D na Androida dla dzieci w wieku 2-4 lat. Dziecko pomaga Mikołajowi
przygotować się do świąt w 10 krótkich poziomach (ok. 1-2 minuty każdy).
Motywy: choinki, Mikołaj, renifery, bałwanki, elfy.

## Poza zakresem
Lektor, edytor poziomów, wybór trudności, Google Play, iOS, konta, reklamy, zbieranie danych.

## Czego gra nie może robić
- Karać: brak przegranej, czasu i punktów. Zły ruch łagodnie wraca na miejsce.
- Wymagać czytania.
- Pozwalać na łatwe, przypadkowe wyjście z poziomu.

## Podejścia
| Opcja | Kompromis |
|---|---|
| **Flutter + Flame (wybrane przez użytkownika)** | Natywna aplikacja, dobra wydajność, brak zależności od WebView. Dart zamiast JS/TS; użytkownik zrezygnował z wymogu JS/TS. |
| Phaser + Capacitor | Silnik JS/TS, ale działa w WebView. |
| React Native | Brak silnika gier, słabe dopasowanie. |
| HTML w przeglądarce | Najprostsze, ale dziecko łatwo wychodzi z gry. |

## Aplikacja
- Tablety z Androidem (głównie) i telefony; orientacja pozioma, pełny ekran, ekran nie gaśnie.
- Działa offline. Instalacja z pliku APK.
- Po zminimalizowaniu gra i dźwięk się zatrzymują.
- Ukończone poziomy (gwiazdki) zapisują się na urządzeniu.

## Sterowanie
- Dwa gesty: dotknięcie i przeciągnięcie jednym palcem.
- Dodatkowe dotknięcia (oparta dłoń) nie przerywają przeciągania.
- Cele min. ok. 2 cm na tablecie, przyciąganie do celu, z dala od krawędzi ekranu.
- Podniesiony przedmiot jest nieco nad palcem.
- Powrót do mapy: przytrzymanie przycisku przez 1 s. Systemowy „wstecz” nie zamyka gry.
- Rodzic może dodatkowo włączyć przypinanie ekranu w Androidzie.
- Animowana rączka pokazuje ruch na starcie i po ok. 6 s bezczynności.

## Poziomy (wszystkie od razu otwarte)
Poziomy 10-14 (w tym wszystkie puzzle) opisuje `2026-12-23-poziomy-11-15-design.md`.
Poziom 15 (Pociąg z prezentami): dziecko przeciąga tory (proste i zakręty) na losową planszę 6x4,
dotknięciem je obraca i zielonym przyciskiem uruchamia pociąg. W czasie jazdy plansza jest zablokowana.
Góry i zaspy trzeba objechać, a most na rzece buduje się sam, gdy prowadzi do niej tor. Gdy toru brakuje, pociąg wraca na start, a tory zostają.
Poziom 16 (Magazyn Mikołaja) opisuje `2026-12-23-magazyn-mikolaja-design.md`.

| # | Poziom | Gest | Zadanie |
|---|---|---|---|
| 1 | Obudź bałwanki | dotknij | Obudź 3 śpiące bałwanki |
| 2 | Ubierz choinkę | przeciągnij | Zawieś 4 bombki w dowolnym miejscu choinki |
| 3 | Czyj to cień? | przeciągnij | Dopasuj Mikołaja, renifera i elfa do cieni |
| 4 | Worki elfów | przeciągnij | Dopasuj prezenty do worków w 3 kolorach |
| 5 | Ulep bałwana | przeciągnij | Ułóż kule: dużą, średnią i małą |
| 6 | Głodne renifery | przeciągnij | Daj reniferom 1, 2 i 3 marchewki |
| 7 | Elfy w chowanego | dotknij | Znajdź 4 elfy za choinkami i prezentami |
| 8 | Znajdź pary | dotknij | Odkryj 3 pary wśród 6 kart |
| 9 | Sanie Mikołaja | przeciągnij | Dokończ wzór z prezentów, sanie odlatują |

Po każdym poziomie: konfetti, radosny dźwięk, gwiazdka na mapie.

## Wygląd i dźwięk
Pastelowa zimowa sceneria, padający śnieg, duże uśmiechnięte postacie z grubym konturem.
Grafika rysowana w kodzie, dźwięki generowane skryptem; bez cudzych plików. Muzykę i dźwięki można wyciszyć osobno.
W tle cicho grają na zmianę 4 melodie z domeny publicznej; nie zagłuszają dźwięków gry i milkną po zminimalizowaniu.

## Kolejność prac
1. Mapa i poziomy 1-2, pierwszy APK.
2. Poziomy 3-10.
3. Dźwięki, ikona, testy, końcowy APK.

## Decyzje wykonawcy
Struktura kodu, paleta, dokładny układ elementów, wersje bibliotek.
