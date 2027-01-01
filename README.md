# Świąteczna Przygoda

Gra-łamigłówka na Androida dla dzieci w wieku 2-4 lat (Flutter + Flame).

Ma 16 poziomów. Malowanie, naklejki, puzzle i „Gdzie jest Mikołaj?” mają po kilka plansz do wyboru.

- Uruchomienie na podłączonym urządzeniu: `flutter run`
- Testy: `flutter test`
- Plik APK: `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`
- Instalacja przez USB: `adb install -r build/app/outputs/flutter-apk/app-release.apk`

Dźwięki tworzy `python3 tool/make_sounds.py`, muzykę `python3 tool/make_music.py`, a ikonę `flutter test tool/render_icon_test.dart`.
Przywitania Mikołaja i elfa (`assets/voices`) to nagrania z ElevenLabs; kwestie i ID głosów są w `docs/superpowers/specs/2026-12-23-przywitania-design.md`.
Zrzuty mapy i nowych plansz zapisuje do `build/boards` polecenie `flutter test tool/render_boards_test.dart`.

## Pomiary wydajności

`flutter test -r expanded tool/profile_boards_test.dart` porównuje obie strony mapy, ekrany wyboru, wszystkie plansze i pełny magazyn. Każdy wiersz `AUD` zawiera nazwę sceny oraz cztery wartości w mikrosekundach. Są to kolejno mediana aktualizacji logiki, mediana i 95. percentyl przygotowania rysunku oraz czas wejścia z dwiema klatkami testowymi. Dla `full` ostatnia wartość obejmuje tylko dwie klatki po symulacji 90 sekund gry.

Wyniki służą do porównań CPU na tym samym komputerze. Płynność na Androidzie należy sprawdzić w trybie `flutter run --profile` na fizycznym urządzeniu.
