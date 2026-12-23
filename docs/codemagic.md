# Publikacja w Google Play przez Codemagic

Pakiet: `com.twirelab.xmas_mini`, nazwa: „Świąteczna Przygoda”.

## 1. Klucz do podpisywania (raz)

```bash
keytool -genkey -v -keystore ~/xmas_mini-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Zapisz plik i hasła w bezpiecznym miejscu, poza repozytorium.

## 2. Repozytorium

Wypchnij projekt do prywatnego repozytorium (GitHub, GitLab lub Bitbucket):

```bash
git init -b main && git add . && git commit -m "Pierwsza wersja"
git remote add origin <adres repozytorium>
git push -u origin main
```

## 3. Codemagic

1. **Add application** → wybierz repozytorium → typ projektu **Flutter App**, konfiguracja `codemagic.yaml`.
2. **Team settings** → **codemagic.yaml settings** → **Code signing identities** → **Android keystores**: wgraj `.jks`,
   podaj hasła, alias `upload` i **Reference name** `xmas_mini_keystore` (musi się zgadzać z `codemagic.yaml`).
3. **Start new build** → workflow **Android AAB** → po zakończeniu pobierz plik `.aab` z artefaktów.

## 4. Google Play Console

1. **Utwórz aplikację** (gra, bezpłatna, język polski).
2. Uzupełnij **Zawartość aplikacji**: politykę prywatności (adres URL), grupę docelową (dzieci, więc obowiązują
   zasady dla rodzin), ankietę treści, bezpieczeństwo danych, deklarację reklam.
3. Uzupełnij stronę w sklepie: opisy, ikona 512×512, grafika 1024×500, zrzuty ekranu.
4. **Testowanie** → utwórz wersję i wgraj `.aab`. Włącz **Podpisywanie aplikacji przez Google Play**.

Nowe konta osobiste muszą przed produkcją przeprowadzić test zamknięty (12 testerów przez 14 dni).

Kolejne wydania: podnieś `version` w `pubspec.yaml` (np. `0.2.0+1`); numer buildu nadaje Codemagic.
