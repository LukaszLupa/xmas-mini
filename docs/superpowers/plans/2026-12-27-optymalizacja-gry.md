# Świąteczna Przygoda — optymalizacja gry, 27.12.2026

Wdrożono zmiany w grafice, podpowiedziach, zarządzaniu obrazami oraz uruchamianiu muzyki. Do wykonania pozostało profilowanie na urządzeniach Android. ADB nie wykrył podłączonego sprzętu.

## Wyniki lokalne

Test Fluttera w trybie debug objął obie strony menu, cztery ekrany wyboru, 39 plansz w 16 poziomach oraz magazyn po 90 sekundach symulacji. Wersja odniesienia zawierała lokalne zmiany automatycznego odlotu sań po 45 paczkach. Obie wersje uruchomiono kolejno na tym samym komputerze.

| Scena | Mediana przygotowania rysunku przed zmianami | Po zmianach |
|---|---:|---:|
| Mapa, strona 1 | 1,395 ms | 0,351 ms |
| Mapa, strona 2 | 1,146 ms | 0,265 ms |
| Powrót na stronę 1 | 0,867 ms | 0,217 ms |
| Cienie, poziom 3 | 0,829 ms | 0,118 ms |
| Karmienie reniferów, poziom 6 | 0,503 ms | 0,181 ms |
| Magazyn po 90 s | 0,887 ms | 0,478 ms |

Tabela podaje wyniki ostatniej pary przebiegów. Test wykorzystuje widok 1280 × 800, DPR 1 oraz 16 kroków rozgrzewki po 50 ms. Dla każdej sceny zbiera 75 próbek z krokiem 1/60 s. Mierzy czas nagrania poleceń Canvas wraz z zakończeniem Picture. Wyniki zależą od JIT, obciążenia komputera i wylosowanych układów. Czas rysowania w teście nie określa FPS na Androidzie. Procedurę można powtórzyć poleceniem `flutter test -r expanded tool/profile_boards_test.dart`.

W osobnym porównaniu czterech plansz naklejek na trzech rozmiarach ekranu mediana czasu otwarcia i trzech klatek testowych spadła ze 157,5 do 87 ms. Wynik otwierania wyboru plansz „Gdzie jest Mikołaj?” był zmienny. W tym samym teście mediana spadła ze 127 do 102 ms, ale w ostatnim pomiarze z dwiema klatkami czas wzrósł ze 119 do 184 ms. Warto zweryfikować ten ekran na telefonie przed dalszymi zmianami.

## Wykonane prace

- [x] Kolorowanki mają gotowe punkty i promienie dla wszystkich sześciu ilustracji. Wcześniejsze obliczenie przy pierwszej podpowiedzi po wyborze koloru zajmowało 31–92 ms w 24 lokalnych próbach. Algorytm pozostał w `test/coloring_test.dart`. Sprawdza zgodność wyników z ilustracjami, trafienie w pole i minimalny promień.
- [x] Mapa używa nagranych rysunków kafelków i dwóch stanów lampek. Kafelki są współdzielone do wyjścia z menu. Powrót z poziomu odświeża gwiazdki. Animacje i dotyk pozostały niezależne od nagrania.
- [x] Poziomy 3, 6 i 14 wykorzystują nagrane ilustracje. Na poziomie 14 pozycja Mikołaja w kolejności rysowania jest ustalana raz, a miniatury współdzielą rysunki postaci. Przycisk startu pociągu omija warstwę przezroczystości przy pełnej widoczności.
- [x] Naklejki wykorzystują jeden zapis rysunku i jedną warstwę dla dwunastu przesunięć białego obrysu.
- [x] SceneArt zwalnia lokalne obrazy i nagrania po usunięciu komponentu. Wspólne zasoby, np. prezenty, zachowują dotychczasowy czas życia. Skala bitmap pozostała bez zmian.
- [x] Magazyn pomija zasłonięte tło i śnieg. Sanie korzystają z dwóch nagranych rysunków z prezentami między nimi. Ustalona skala sań nie wymaga tworzenia kolejnych wektorów.
- [x] Przy wyciszeniu lub ukryciu gry odtwarzacz odkłada załadowanie pierwszego utworu. Test z zastępczym odtwarzaczem sprawdza także zmianę wyciszenia podczas ładowania.

## Weryfikacja

- [x] Porównanie obrazu na ekranach 1024 × 768, 1280 × 720 i 915 × 412. Wykonano 27 porównań scen, 15 dodatkowych porównań naklejek i miniatur oraz 6 porównań pustych i załadowanych sań. Obrazy w każdej parze były identyczne. Wyłączono losowy śnieg i ustalono narożniki girland.
- [x] Test zwalniania obrazów wykonał po 20 cykli mapa → wybór → plansza → mapa dla poziomów 10, 11, 13 i 14. Po każdym powrocie liczba śledzonych uchwytów ui.Image wynosiła zero. Zużycie pamięci całego procesu i GPU wymaga osobnego pomiaru.
- [x] Analiza statyczna i pełny zestaw testów Fluttera.

## Pomiary na urządzeniach Android

- [ ] Uruchomić `flutter run --profile` na słabszym telefonie i typowym tablecie. Zapisać model, rozdzielczość i odświeżanie. Powtórzyć scenariusze co najmniej trzy razy na każdej wersji.
- [ ] W DevTools porównać czasy UI i rasteryzacji, p95, odsetek klatek ponad budżet oraz najdłuższe klatki. Przy 60 Hz przyjąć 16,7 ms na każdy etap i cel poniżej 1% spóźnionych klatek w ustalonej rozgrywce.
- [ ] Zmierzyć zimny start, pierwsze powitanie i efekt, wejście do wyboru plansz, pierwszą podpowiedź po wyborze koloru, lot Mikołaja, przeciąganie dwoma palcami, jazdę pociągu, pełny magazyn, odlot i powrót sań, konfetti i wznowienie z tła.
- [ ] Porównać pamięć procesu, stertę Dart i zasoby graficzne po rozgrzaniu oraz po kolejnych seriach przejść. Przy presji pamięci sprawdzić dobór rozdzielczości tła poziomu 14, które ma 2424 × 1464 piksele i zajmuje około 13,5 MiB przy czterech bajtach na piksel.
