// CPU comparison only. Run with flutter test -r expanded tool/profile_boards_test.dart.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:swiateczna_przygoda/game.dart';
import 'package:swiateczna_przygoda/levels.dart';
import 'package:swiateczna_przygoda/main.dart';

void main() {
  testWidgets('compare scene update and picture recording in microseconds', (
    tester,
  ) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = ChristmasGame();
    await tester.pumpWidget(GameApp(game));

    // The opening sample includes mounting the scene and two widget frames.
    // It excludes GPU work and is independent of the steady-state samples.
    Future<void> sample(String scene, [void Function()? open]) async {
      final opening = Stopwatch()..start();
      open?.call();
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (i == 1) opening.stop();
      }
      final updates = <int>[], draws = <int>[];
      for (var i = 0; i < 75; i++) {
        final recorder = PictureRecorder();
        final canvas = Canvas(recorder);
        final watch = Stopwatch()..start();
        game.update(1 / 60);
        watch.stop();
        updates.add(watch.elapsedMicroseconds);
        watch
          ..reset()
          ..start();
        game.render(canvas);
        final picture = recorder.endRecording();
        watch.stop();
        draws.add(watch.elapsedMicroseconds);
        picture.dispose();
      }
      updates.sort();
      draws.sort();
      // ignore: avoid_print
      print(
        'AUD $scene ${updates[37]} ${draws[37]} ${draws[71]} ${opening.elapsedMicroseconds}',
      );
    }

    for (var page = 0; page < 2; page++) {
      game.page = page;
      await sample('map$page', game.showMap);
    }
    for (final (i, boards) in levels.indexed) {
      if (boards.length > 1) {
        await sample('pick${i + 1}', () => game.openLevel(i));
      }
      for (var b = 0; b < boards.length; b++) {
        await sample('${i + 1}.${b + 1}', () => game.openLevel(i, b));
      }
    }
    for (var i = 0; i < 900; i++) {
      game.update(.1);
    }
    await sample('full');
    game.page = 0;
    await sample('map0again', game.showMap);
  });
}
