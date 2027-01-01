# Poziom 16 — automatyczny odlot Mikołaja

Mikołaj odlatuje natychmiast po przyjęciu 45. paczki w każdym kursie. Gracz nie może wysłać go wcześniej. Zmiana dotyczy wyłącznie Magazynu Mikołaja.

## 1. Testy zachowania w `test/game_test.dart`

- [x] Zastąpić scenariusze używające `level.sendButton`. Przy 44 paczkach sanie nadal stoją. Dotknięcie dawnego miejsca przycisku (1180, 790) i nietrafiony upust nie uruchamiają lotu.
- [x] Przygotować 44 paczki przez `sleigh.put`, a 45. przeciągnąć gestem. Zweryfikować natychmiastowy start. Przy dwóch równoczesnych gestach drugi prezent wraca na miejsce, a lot rozpoczyna się tylko raz.
- [x] Zachować kontrole ruchu taśm, czasu lotu i powrotu pustych, małych sań. Po pierwszym powrocie pojawia się ✓. Sprawdzić kolejny kurs od zera do 45 bez powielenia ✓.
- [x] Sprawdzić, że po trzech paczkach rączka nadal wskazuje przeciąganie. Zachować test przejścia całego poziomu według podpowiedzi, z faktycznym załadunkiem wszystkich 45 paczek. Limit 80 iteracji obejmuje też oczekiwanie na prezenty i lot. Jeśli okaże się za niski, dostosować go tylko dla poziomu 16.

## 2. Mechanika i interfejs w `lib/warehouse.dart`

- [x] Dodać stałą `packagesPerTrip = 45` w `WarehouseLevel`. W `drop` po udanym `sleigh.put` sprawdzić długość `sleigh.load`. Przy 45 wywołać `sleigh.send` w tym samym zdarzeniu. Zachować pojedynczy dźwięk przyjęcia paczki.
- [x] Wykorzystać istniejącą blokadę `!sleigh.home`, opróżnianie sań poza ekranem i dodawanie ✓ tylko po pierwszym powrocie. Pozostawić `SantaSleigh.biggest = 15` jako limit wielkości sań i widocznej sterty.
- [x] Usunąć pole `sendButton`, tworzenie `TapPic` w `build`, rysowanie `_sendIcon` i metodę `_send` wraz z reakcją pustych sań. Nie pozostawiać obszaru dotyku.
- [x] W `nextHint` usunąć wskazanie przycisku po trzech paczkach. Do pierwszego odlotu wskazywać dostępne paczki i sanie, podczas pierwszego lotu wstrzymać podpowiedź, po powrocie zachować priorytet ✓.

## 3. Weryfikacja i dokumentacja

- [x] Uaktualnić opis rozgrywki, sań, podpowiedzi i testów w `docs/superpowers/specs/2026-12-23-magazyn-mikolaja-design.md`.
- [x] Uruchomić `flutter test test/game_test.dart --plain-name 'level 16'`, następnie `flutter test` i `flutter analyze`.
- [x] Sprawdzić w grze brak ikony wysyłania przed lotem i po powrocie oraz możliwość zakończenia poziomu przez ✓ i zdobycia gwiazdki.
