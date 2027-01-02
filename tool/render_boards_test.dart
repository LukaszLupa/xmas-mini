// Saves a screenshot of the map, every picker and every new board.
// Run: flutter test tool/render_boards_test.dart (output: build/boards)
import 'dart:io';
import 'dart:ui';

import 'package:flame/extensions.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:swiateczna_przygoda/art.dart';
import 'package:swiateczna_przygoda/game.dart';
import 'package:swiateczna_przygoda/levels.dart';
import 'package:swiateczna_przygoda/main.dart';
import 'package:swiateczna_przygoda/warehouse.dart';

void main() {
  for (final (name, size) in const [
    ('tablet', Size(1280, 800)),
    ('phone', Size(915, 412)),
    ('store', Size(1920, 1080)), // Google Play wants 16:9 screenshots
  ]) {
    testWidgets('render boards on a $name', (tester) async {
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({
        'stars': ['0', '4'],
      });
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final game = ChristmasGame();
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: GameApp(game)));
      Future<void> shot(String file) async {
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final data = await image.toByteData(format: ImageByteFormat.png);
          File('build/boards/$name-$file.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(data!.buffer.asUint8List());
        });
      }

      Future<void> wait(double seconds) async {
        for (var t = 0.0; t < seconds; t += .05) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      // All icons are in place; Santa takes off after 4 s.
      await wait(1.2);
      await shot('map');
      game.showPrivacy();
      await shot('privacy-gate');
      game.closePrivacy();
      await wait(5.2);
      await shot('map-santa');
      Future<void> tap(double x, double y) =>
          tester.tapAt(game.camera.localToGlobal(Vector2(x, y)).toOffset());
      await tap(940, 800);
      await wait(1);
      await shot('map-2');
      await tap(660, 800);
      await wait(1);
      await tap(960, 540);
      await wait(.1);
      await shot('map-iris');
      await wait(1);
      for (final i in [1, 9, 10, 11, 12, 13, 14, 15]) {
        if (levels[i].length > 1) {
          game.openLevel(i);
          await shot('${i + 1}-picker');
        }
        for (var b = 0; b < levels[i].length; b++) {
          game.openLevel(i, b);
          await shot('${i + 1}-${b + 1}');
        }
      }
      // Still level 16: three full zones and the biggest sleigh.
      final warehouse = game.scene! as WarehouseLevel;
      for (var i = 0; i < 15; i++) {
        warehouse.sleigh.put([red, green, blue][i % 3]);
      }
      await wait(90);
      await shot('16-full');
    });
  }
}
