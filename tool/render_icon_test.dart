// Renders the launcher icon from the game's art.
// Run: flutter test tool/render_icon_test.dart
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:swiateczna_przygoda/art.dart';

Future<void> save(String path, int px, void Function(Canvas) draw) async {
  final recorder = PictureRecorder();
  draw(
    Canvas(recorder)
      ..scale(px / 108)
      ..translate(54, 54),
  );
  final image = await recorder.endRecording().toImage(px, px);
  final data = await image.toByteData(format: ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  testWidgets('render icon', (tester) async {
    await tester.runAsync(() async {
      const res = 'android/app/src/main/res';
      const sizes = {
        'mdpi': 1.0,
        'hdpi': 1.5,
        'xhdpi': 2.0,
        'xxhdpi': 3.0,
        'xxxhdpi': 4.0,
      };
      for (final MapEntry(key: name, value: k) in sizes.entries) {
        // Adaptive icons: 108 dp canvas, only the middle 66 dp is always visible.
        await save(
          '$res/mipmap-$name/ic_launcher_foreground.png',
          (108 * k).round(),
          scaled(santa, .155),
        );
        await save('$res/mipmap-$name/ic_launcher.png', (48 * k).round(), (c) {
          c.drawPath(
            circle(0, 0, 54),
            Paint()..color = const Color(0xFF9FD0F0),
          );
          scaled(santa, .24)(c);
        });
      }
    });
  });
}
