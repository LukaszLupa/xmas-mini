import 'dart:math';

import 'package:flame/components.dart';

import 'art.dart';
import 'game.dart';
import 'levels.dart';
import 'pieces.dart';

/// Lets the child choose one of the boards of a level.
class Picker extends Component with HasGameReference<ChristmasGame>, SceneArt {
  Picker(this.index);

  final int index;

  @override
  void onLoad() {
    final boards = levels[index];
    final n = boards.length;
    final (cols, w, h) = switch (n) {
      <= 4 => (2, 500.0, 370.0),
      <= 6 => (3, 400.0, 370.0),
      <= 8 => (4, 300.0, 370.0),
      _ => (5, 280.0, 180.0),
    };
    final rows = (n / cols).ceil();
    // Crowded thumbnails share the same characters across multiple boards.
    final parts = <Painter, Painter>{};
    Painter reuse(Painter draw) =>
        parts.putIfAbsent(draw, () => recorded(draw));
    for (var i = 0; i < n; i++) {
      final board = boards[i]();
      final all = board.pictureSize;
      final k = min((w - 28) / all.width, (h - 28) / all.height);
      final picture = bitmap(
        scaled(board.preview(reuse), k),
        all.width * k,
        all.height * k,
      );
      late final TapPic card;
      add(
        card = TapPic(
          (c) {
            shape(
              c,
              box(
                -all.width * k / 2 - 14,
                -all.height * k / 2 - 14,
                all.width * k + 28,
                all.height * k + 28,
                22,
              ),
              white,
              line: 9,
            );
            picture(c);
          },
          w,
          h,
          x: 800 + (i % cols - (cols - 1) / 2) * (w + 25),
          y: 450 + (i ~/ cols - (rows - 1) / 2) * (h + 40),
          onTap: () => game.enter(card, index, i),
        ),
      );
    }
    add(HoldButton(game.showMap, x: 95, y: 95));
  }
}
