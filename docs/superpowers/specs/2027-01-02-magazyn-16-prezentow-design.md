# Magazyn Mikołaja: odlot po 16 prezentach

Status: zaakceptowany przez użytkownika 2027-01-02.
Zmienia `2026-12-23-magazyn-mikolaja-design.md`; reszta tamtych zasad obowiązuje.

## Cel
Mikołaj odlatuje po 16 prezentach, a dziecko widzi w saniach każdy włożony prezent
w tym kolorze, który włożyło.

## Zasady
- 16. prezent od razu rozpoczyna lot, bez przycisku.
- W saniach widać wszystkie 16, w układzie 4 × 4, w kolejności i kolorach wkładania.
- Sanie rosną przez wszystkie 16 prezentów (dotąd przez 15), do tego samego największego rozmiaru.
- Bez zmian: lot, powrót pustych sań, ✓, podpowiedzi, taśmy, strefy.

## Stan zastany
Kolory w saniach już zgadzają się z włożonymi (sprawdzone na renderze, nie na urządzeniu).
Wystarczy to zabezpieczyć testem.

## Podejścia
Jedno sensowne: zmienić liczby w istniejącym mechanizmie. Limit widocznych prezentów (15)
i próg odlotu (45) stają się jedną stałą, 16. Osobne stałe pozwoliłyby je rozdzielić,
czego nikt nie potrzebuje.

## Nie-cele
Licznik prezentów, nowy układ sań, nowe rysunki i dźwięki.
