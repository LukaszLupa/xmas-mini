import 'dart:math';

import 'package:flutter/widgets.dart';

import 'art.dart';

/// The parental gate and the privacy policy, shown over the map.
class PrivacyOverlay extends StatefulWidget {
  const PrivacyOverlay({required this.onClose, this.random, super.key});

  static const id = 'privacy';

  final VoidCallback onClose;
  final Random? random;

  @override
  State<PrivacyOverlay> createState() => _PrivacyOverlayState();
}

class _PrivacyOverlayState extends State<PrivacyOverlay> {
  static const _words = [
    'jeden', 'dwa', 'trzy', 'cztery', 'pięć', //
    'sześć', 'siedem', 'osiem', 'dziewięć',
  ];

  // A number written as a word: a 2-4 year old can neither read it nor
  // match it to a digit.
  late final int _answer = 1 + (widget.random ?? Random()).nextInt(9);
  bool _passed = false;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xEE000000),
    child: SafeArea(
      child: DefaultTextStyle(
        style: const TextStyle(color: ink, fontSize: 20, height: 1.4),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 900),
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _passed ? 'Polityka prywatności' : 'Dla rodziców',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    _Button('✕', onTap: widget.onClose, label: 'Zamknij'),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(child: _passed ? _policy() : _gate()),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _gate() => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Aby przejść dalej, dotknij liczby: ${_words[_answer - 1]}.'),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var n = 1; n <= 9; n++)
              _Button(
                '$n',
                // A wrong guess closes the gate so it cannot be tapped through.
                onTap: n == _answer
                    ? () => setState(() => _passed = true)
                    : widget.onClose,
              ),
          ],
        ),
      ],
    ),
  );

  Widget _policy() => const SingleChildScrollView(child: Text(policyText));
}

class _Button extends StatelessWidget {
  const _Button(this.text, {required this.onTap, this.label});

  final String text;
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: blue,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ),
  );
}

// Keep in step with privacy/index.html, the copy linked from Google Play.
const policyText = '''
Polityka prywatności aplikacji „Świąteczna Przygoda”
Obowiązuje od: 1 stycznia 2027 r.

1. Kto odpowiada za aplikację
Aplikację „Świąteczna Przygoda” (Android, identyfikator com.twirelab.xmas_mini) udostępnia Twirelab, Słoneczna 6, 62-613 Zielenie, Polska. Kontakt w sprawach prywatności: lukasz.lupa@twirelab.com.

2. Dla kogo jest aplikacja
To gra-łamigłówka dla dzieci w wieku 2–4 lat. Ta polityka jest napisana dla rodziców i opiekunów.

3. Nie zbieramy żadnych danych osobowych
Aplikacja nie zbiera, nie wysyła i nie udostępnia żadnych danych osobowych ani danych o urządzeniu. W szczególności:
• nie wymaga zakładania konta, logowania ani podawania imienia, wieku czy adresu e-mail;
• nie ma dostępu do internetu – wersja z Google Play nie prosi o uprawnienie do sieci, więc nie może niczego wysłać;
• nie prosi o żadne uprawnienia: aparat, mikrofon, lokalizację, kontakty, zdjęcia ani pliki;
• nie zawiera reklam, zakupów w aplikacji, analityki, śledzenia ani narzędzi firm trzecich, które zbierają dane;
• nie odczytuje identyfikatora reklamowego (AAID) ani innych identyfikatorów urządzenia;
• nie ma funkcji społecznościowych, czatu ani linków do zewnętrznych stron.

4. Co aplikacja zapisuje na urządzeniu
Żeby dziecko mogło wrócić do gry, aplikacja zapisuje w pamięci telefonu lub tabletu:
• postęp w grze (ukończone poziomy i zdobyte gwiazdki);
• ustawienia dźwięku (czy muzyka i efekty są wyciszone).
Te informacje nie pozwalają nikogo zidentyfikować i nigdy nie opuszczają urządzenia za sprawą aplikacji. Nie mamy do nich dostępu. System Android może je uwzględnić w kopii zapasowej konta Google użytkownika, jeśli kopia zapasowa jest włączona w ustawieniach urządzenia; tę kopię obsługuje Google, nie my.

5. Przechowywanie i usuwanie danych
Zapisany postęp i ustawienia zostają na urządzeniu, dopóki aplikacja jest zainstalowana. Możesz je usunąć w każdej chwili: Ustawienia → Aplikacje → Świąteczna Przygoda → Pamięć → Wyczyść dane albo odinstalowując aplikację.

6. Bezpieczeństwo
Ponieważ aplikacja nie przesyła żadnych danych, nie istnieje serwer, na którym mogłyby wyciec. Zapisany postęp jest chroniony mechanizmami systemu Android i inne aplikacje nie mają do niego dostępu.

7. Dzieci
Aplikacja jest przeznaczona dla dzieci i zgodnie z tym nie zbiera od nich żadnych danych osobowych. Spełnia wymagania Programu dla rodzin Google Play, a także zasady RODO i amerykańskiej ustawy COPPA, ponieważ nie przetwarza danych osobowych dzieci.

8. Twoje prawa
Nie przetwarzamy Twoich danych osobowych, więc nie mamy czego udostępnić, poprawić ani usunąć. Jeśli masz pytania, napisz na adres podany w punkcie 1. Masz też prawo złożyć skargę do organu nadzorczego, w Polsce – do Prezesa Urzędu Ochrony Danych Osobowych (uodo.gov.pl).

9. Zmiany polityki
Jeśli aplikacja zacznie działać inaczej (np. dostanie dostęp do internetu), zaktualizujemy tę stronę i datę na górze przed wydaniem takiej wersji.''';
