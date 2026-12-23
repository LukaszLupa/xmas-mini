# Osobne wyciszanie muzyki i dźwięków

Status: zaakceptowany 2026-12-23.

## Cel
Rodzic może wyłączyć melodie w tle i zostawić dźwięki gry, albo odwrotnie.

## Poza zakresem
Regulacja głośności, ekran ustawień, blokada rodzicielska.

## Podejścia
| Opcja | Kompromis |
|---|---|
| **Dwa przyciski na mapie (wybrane)** | Najmniej kodu; dziecko może przypadkiem kliknąć każdy z nich. |
| Okienko ustawień pod jednym przyciskiem | Dodatkowy ekran dla dwóch przełączników. |

## Projekt
- Prawa kolumna mapy: nutka (muzyka) nad głośnikiem (dźwięki). Wyłączony przycisk ma czerwone przekreślenie.
- `Sound.musicMuted` wycisza tylko melodie, `Sound.soundsMuted` tylko efekty.
- Oba ustawienia zapisują się osobno. Gdy ich brak, obowiązuje dawne `muted`.
- Po zminimalizowaniu muzyka nadal milknie.
