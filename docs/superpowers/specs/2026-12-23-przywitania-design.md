# Przywitania Mikołaja i elfa

Status: zaakceptowany 2026-12-23.

## Cel
Po uruchomieniu gry i po powrocie do menu dziecko słyszy przywitanie od Mikołaja albo elfa.

## Poza zakresem
Mówiąca postać na ekranie, inne kwestie niż przywitania.

## Podejścia
| Opcja | Kompromis |
|---|---|
| **Nagrania generowane raz i dołączone do gry (wybrane)** | Działa bez internetu; nowa kwestia wymaga nowego wydania. |
| Generowanie w trakcie gry | Wymaga internetu i klucza API w aplikacji dla dzieci. |

## Projekt
| Postać | ID głosu | Styl | Kwestie |
|---|---|---|---|
| Mikołaj | 8JCUMl9Ev0c6NwL19LvI | spokojny, stonowany | Witaj! / Miło cię widzieć! / Dzień dobry! |
| Elf | ujcXHLWtGPYXnqBoMBgg | entuzjastyczny, wysoki | Hurra, jesteś! / Cześć! Pobawmy się! / Hej, hej! Super, że jesteś! |

- Postacie zapisane w `lib/sound.dart`, pliki w `assets/voices/`, model `eleven_v4`.
- Losowana jest postać, potem jedna z jej 3 kwestii.
- Przywitanie: start gry i powrót do menu. Nie przy przewijaniu stron mapy ani po wznowieniu zminimalizowanej gry.
- Przycisk głośnika wycisza przywitania. Nowe przerywa poprzednie.
- Dźwięk ładuje się w tle: pierwsze przywitanie czeka, aż będzie gotowy.
