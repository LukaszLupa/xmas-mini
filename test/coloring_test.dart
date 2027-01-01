import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:swiateczna_przygoda/coloring.dart';

void main() {
  for (final (index, board) in coloringPictures.indexed) {
    test('coloring board ${index + 1} has up-to-date hint targets', () {
      final picture = ColoringPicture(board, (_) {});
      expect(picture.middles, hasLength(board.areas.length));
      expect(picture.middles, picture.calculateMiddles());
      for (final (i, (point, radius)) in picture.middles.indexed) {
        expect(picture.areaAt(point), i);
        expect(radius, greaterThanOrEqualTo(35));
      }
    });
  }
}

extension on ColoringPicture {
  // Compute the largest free circle per area only when verifying the artwork.
  List<(Offset, double)> calculateMiddles() {
    final width = size.x, height = size.y;
    const step = 10.0;
    final cols = width ~/ step, rows = height ~/ step;
    final owner = [
      for (var y = 0; y < rows; y++)
        [
          for (var x = 0; x < cols; x++)
            areaAt(
              Offset((x + .5) * step - width / 2, (y + .5) * step - height / 2),
            ),
        ],
    ];
    final best = List.filled(areas.length, (Offset.zero, 0.0));
    bool free(int x, int y, int r, int area) {
      for (var i = 0; i < 16; i++) {
        final d = Offset.fromDirection(i * pi / 8, r.toDouble());
        final cx = x + d.dx.round(), cy = y + d.dy.round();
        if (cx < 0 || cy < 0 || cx >= cols || cy >= rows) return false;
        if (owner[cy][cx] != area) return false;
      }
      return true;
    }

    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final area = owner[y][x];
        var r = 0;
        while (free(x, y, r + 1, area)) {
          r++;
        }
        if ((r + .5) * step > best[area].$2) {
          best[area] = (
            Offset((x + .5) * step - width / 2, (y + .5) * step - height / 2),
            (r + .5) * step,
          );
        }
      }
    }
    return best;
  }
}
