import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:swiateczna_przygoda/game.dart';
import 'package:swiateczna_przygoda/levels.dart';
import 'package:swiateczna_przygoda/main.dart';
import 'package:swiateczna_przygoda/pieces.dart';

void main() {
  testWidgets('leaving a picker or board releases its images', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final game = ChristmasGame();
    await tester.pumpWidget(GameApp(game));
    Future<void> mountScene() async {
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 32));
      }
    }

    // Warm up the shared menu art before tracking per-scene images.
    await mountScene();
    final live = <ui.Image>{};
    final created = ui.Image.onCreate;
    final disposed = ui.Image.onDispose;
    addTearDown(() {
      ui.Image.onCreate = created;
      ui.Image.onDispose = disposed;
    });
    ui.Image.onCreate = (image) {
      created?.call(image);
      live.add(image);
    };
    ui.Image.onDispose = (image) {
      disposed?.call(image);
      live.remove(image);
    };
    for (var pass = 0; pass < 20; pass++) {
      for (final index in [9, 10, 12, 13]) {
        game.openLevel(index);
        await mountScene();
        expect(live, hasLength(levels[index].length));
        final previews = live.toSet();
        game.openLevel(index, pass % levels[index].length);
        await mountScene();
        expect(live.intersection(previews), isEmpty);
        game.showMap();
        await mountScene();
        expect(live, isEmpty, reason: 'pass $pass, level ${index + 1}');
      }
    }
  });

  testWidgets('only the warehouse hides the outdoor layers', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final game = ChristmasGame();
    await tester.pumpWidget(GameApp(game));
    await tester.pump(const Duration(milliseconds: 50));
    final sky = game.world.children.whereType<Background>().single;
    final snow = game.world.children.whereType<Snow>().single;
    game.openLevel(15);
    await tester.pump(const Duration(milliseconds: 50));
    expect(sky.isVisible, isFalse);
    expect(snow.isVisible, isFalse);
    game.showMap();
    await tester.pump(const Duration(milliseconds: 50));
    expect(sky.isVisible, isTrue);
    expect(snow.isVisible, isTrue);
  });
}
