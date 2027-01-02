// Renders Google Play store graphics into build/store.
// Run: flutter test tool/render_store_test.dart
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:swiateczna_przygoda/art.dart';

Future<void> save(String path, int w, int h, void Function(Canvas) draw) async {
  final recorder = PictureRecorder();
  draw(Canvas(recorder));
  final image = await recorder.endRecording().toImage(w, h);
  final data = await image.toByteData(format: ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  testWidgets('render store graphics', (tester) async {
    await tester.runAsync(() async {
      const sky = Color(0xFF9FD0F0);
      // Play masks the icon itself, so fill the whole square.
      await save('build/store/icon-512.png', 512, 512, (c) {
        c.drawColor(sky, BlendMode.src);
        c.translate(256, 256);
        scaled(santa, 1.0, 0, -10)(c);
      });
      // No text: flutter test has no real fonts, and Play overlays UI on it.
      await save('build/store/feature-1024x500.png', 1024, 500, (c) {
        c.drawColor(sky, BlendMode.src);
        c.drawPath(oval(512, 470, 1400, 160), Paint()..color = white);
        scaled(tree, .62, 190, 290)(c);
        scaled(santa, .9, 512, 270)(c);
        scaled(reindeer, .8, 800, 300)(c);
        scaled(present(red), .6, 330, 400)(c);
        scaled(present(green), .6, 660, 410)(c);
        for (final (x, y) in [(90.0, 80.0), (420.0, 60.0), (640.0, 90.0), (950.0, 70.0)]) {
          scaled(snowflake, .35, x, y)(c);
        }
      });
    });
  });
}
