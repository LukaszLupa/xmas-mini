# Poziomy 11-15: projekt

Status: zaakceptowany przez użytkownika 2026-12-23.
Rozszerza `2026-12-23-swiateczna-przygoda-design.md`; tamte zasady (brak przegranej, czasu
i czytania, cele min. 2 cm, dotknięcie i przeciągnięcie) nadal obowiązują.

Zmiana 2026-12-23: puzzle z poziomu 8 przeniesione do poziomu z puzzlami; gra ma 14 poziomów,
a poziomy 11-15 z tego projektu to teraz 10-14 (puzzle: 13, 7 plansz).

## Cel
Pięć nowych poziomów dla dzieci w wieku 2-4 lat. Poziomy 1-10 zostają bez zmian.
Mapa mieści 15 poziomów na jednym ekranie (3 rzędy po 5).

## Poziomy
Malowanie, Naklejki, Puzzle i Mikołaj zaczynają się od wspólnego ekranu wyboru z miniaturami.
Gwiazdkę na mapie daje ukończenie dowolnej planszy.

| # | Poziom | Jak działa | Plansze |
|---|---|---|---|
| 11 | Malowanie | Dotknij koloru, potem fragmentu obrazka. Kolory można zmieniać, zielony przycisk ✓ kończy. | 6: Mikołaj, renifer, bałwan, choinka, elf, sanie |
| 12 | Naklejki | 10 naklejek pasujących do planszy przeciąga się w dowolne miejsce i można je przesuwać. ✓ kończy. | 4: Mikołaj w saniach, Rudolf z czerwonym nosem, choinka w salonie, warsztat elfów |
| 13 | Labirynt | Prowadź elfa palcem do prezentu; ściany go zatrzymują. | Za każdym razem nowy |
| 14 | Puzzle | Jak w poziomie 8, który zostaje. | 6: po dwa zestawy z 4, 6 i 9 części |
| 15 | Gdzie jest Mikołaj? | Dotknij ukrytego Mikołaja. Inne postacie tylko podskakują. | 10: las, warsztat, lodowisko, jarmark, stajnia, salon, górka saneczkowa, dachy, stacja kolejki, bitwa na śnieżki |

Labirynt zawsze ma rozwiązanie: generator łączy wszystkie pola, a test sprawdza trasę
do prezentu w 1000 labiryntów.

Plansze z Mikołajem mają około 25-40 postaci i przedmiotów. Mikołaj ma stałe miejsce,
a widoczny cel ma co najmniej 2 cm na tablecie. Mylą elfy i bałwanki w czerwonych czapkach.

## Podejścia
| Opcja | Kompromis |
|---|---|
| **Grafika rysowana w kodzie (wybrane)** | Pasuje do obecnego stylu i używa gotowych postaci; sceny są prostsze. |
| Pliki graficzne | Bogatsze, ale odstają stylem i trudniej je pokolorować. |

## Poza zakresem
Zapisywanie prac (obrazek i naklejki znikają po wyjściu), malowanie pędzlem,
losowanie kryjówek Mikołaja.

## Kolejność prac
1. Mapa, ekran wyboru i labirynt.
2. Puzzle i malowanie.
3. Naklejki.
4. 10 plansz z Mikołajem.
5. Testy przejścia każdej planszy i rozmiaru celów, obejrzenie wszystkich ekranów
   (tablet i telefon), aktualizacja dokumentacji, nowy APK.

## Decyzje wykonawcy
- W poziomie 15 rączka z podpowiedzią pojawia się po 20 s bez dotknięcia, a miniatury nie pokazują Mikołaja.
- W malowaniu pola wewnątrz postaci mają co najmniej ok. 1 cm wolnego miejsca, bo mniejszy podział
  obrazka na 2 cm odebrałby mu szczegóły. Lekko chybione dotknięcie w niebo lub śnieg trafia w najbliższe pole.
