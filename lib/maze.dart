import 'dart:collection';
import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import 'art.dart';
import 'levels.dart';
import 'pieces.dart';
import 'sound.dart';

typedef Cell = (int x, int y);

/// A maze in which every cell can be reached from every other one.
class Maze {
  Maze(this.cols, this.rows, Random random) {
    // Depth-first carving: each new cell is joined to one already visited.
    final trail = [(0, 0)];
    final seen = {(0, 0)};
    while (trail.isNotEmpty) {
      final at = trail.last;
      final next = _around(at).where((c) => !seen.contains(c)).toList();
      if (next.isEmpty) {
        trail.removeLast();
        continue;
      }
      final to = next[random.nextInt(next.length)];
      _passages.addAll([(at, to), (to, at)]);
      seen.add(to);
      trail.add(to);
    }
  }

  final int cols;
  final int rows;
  final _passages = <(Cell, Cell)>{};

  bool joined(Cell a, Cell b) => _passages.contains((a, b));

  Iterable<Cell> _around(Cell c) => [
    (c.$1 + 1, c.$2),
    (c.$1 - 1, c.$2),
    (c.$1, c.$2 + 1),
    (c.$1, c.$2 - 1),
  ].where((n) => n.$1 >= 0 && n.$2 >= 0 && n.$1 < cols && n.$2 < rows);

  /// The shortest way including both ends, or null when there is none.
  List<Cell>? path(Cell from, Cell to) {
    final cameFrom = <Cell, Cell?>{from: null};
    final queue = Queue.of([from]);
    while (queue.isNotEmpty) {
      final at = queue.removeFirst();
      if (at == to) {
        final way = <Cell>[];
        for (Cell? c = to; c != null; c = cameFrom[c]) {
          way.add(c);
        }
        return way.reversed.toList();
      }
      for (final n in _around(at)) {
        if (!joined(at, n) || cameFrom.containsKey(n)) continue;
        cameFrom[n] = at;
        queue.add(n);
      }
    }
    return null;
  }
}

class MazeLevel extends Level {
  static const cols = 7, rows = 5, side = 160.0;
  static const start = (0, rows - 1), goal = (cols - 1, 0);

  final maze = Maze(cols, rows, Random());
  late final MazeElf elfPic;
  late final Pic _present;

  static Vector2 center(Cell c) =>
      Vector2(240 + side * (c.$1 + .5), 50 + side * (c.$2 + .5));

  @override
  void build() {
    add(Pic(_paint, cols * side, rows * side, x: 800, y: 450));
    final end = center(goal);
    add(_present = Pic(present(red), 150, 160, x: end.x, y: end.y, k: .8));
    add(elfPic = MazeElf(maze, start, onArrived: _arrived));
  }

  void _arrived() {
    if (elfPic.cell != goal || done) return;
    _present.hop();
    finish();
  }

  void _paint(Canvas c) {
    c.translate(-cols * side / 2, -rows * side / 2);
    shape(
      c,
      box(-14, -14, cols * side + 28, rows * side + 28, 30),
      const Color(0xFFFFF6E3),
      line: 9,
    );
    final walls = Path()
      ..addRect(const Rect.fromLTWH(0, 0, cols * side, rows * side));
    for (var x = 0; x < cols; x++) {
      for (var y = 0; y < rows; y++) {
        if (x + 1 < cols && !maze.joined((x, y), (x + 1, y))) {
          walls
            ..moveTo((x + 1) * side, y * side)
            ..lineTo((x + 1) * side, (y + 1) * side);
        }
        if (y + 1 < rows && !maze.joined((x, y), (x, y + 1))) {
          walls
            ..moveTo(x * side, (y + 1) * side)
            ..lineTo((x + 1) * side, (y + 1) * side);
        }
      }
    }
    c.drawPath(walls, stroke(ink, 26));
    c.drawPath(walls, stroke(green, 14));
  }

  /// Leads to the first corner on the way to the present.
  @override
  Hint? nextHint() {
    final way = maze.path(elfPic.cell, goal)!;
    if (way.length < 2) return null;
    var end = 1;
    while (end + 1 < way.length &&
        way[end + 1].$1 - way[end].$1 == way[1].$1 - way[0].$1 &&
        way[end + 1].$2 - way[end].$2 == way[1].$2 - way[0].$2) {
      end++;
    }
    return (elfPic.position, center(way[end]));
  }
}

/// Follows the finger from cell to cell, only where there is no wall.
class MazeElf extends Pic with Touchable {
  MazeElf(this.maze, this.cell, {required this.onArrived})
    : super(scaled(elf, .37), 150, 150, priority: 10) {
    position = MazeLevel.center(cell);
  }

  final Maze maze;
  final void Function() onArrived;
  Cell cell;

  /// Cells still to walk through, in order.
  final trail = Queue<Cell>();
  final _finger = Vector2.zero();

  @override
  void down(Vector2 p) {
    _finger.setFrom(p);
    Sound.play('pop');
  }

  @override
  void move(Vector2 p) {
    // A fast finger reports few points; the ones in between must count too.
    final from = _finger.clone();
    final parts = (from.distanceTo(p) / 40).ceil();
    for (var i = 1; i <= parts; i++) {
      _stepTowards(from + (p - from) * (i / parts));
    }
    _finger.setFrom(p);
  }

  void _stepTowards(Vector2 p) {
    const side = MazeLevel.side;
    while (true) {
      final d = p - MazeLevel.center(cell);
      final (x, y) = cell;
      final sideways = (x + d.x.sign.toInt(), y);
      final upright = (x, y + d.y.sign.toInt());
      // More than half a cell away means the finger is in another cell.
      final wanted = [
        if (d.x.abs() > side / 2) (d.x.abs(), sideways),
        if (d.y.abs() > side / 2) (d.y.abs(), upright),
      ]..sort((a, b) => b.$1.compareTo(a.$1));
      final next = wanted
          .map((w) => w.$2)
          .where((c) => maze.joined(cell, c))
          .firstOrNull;
      if (next == null) return;
      cell = next;
      trail.add(cell);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (trail.isEmpty) return;
    var left = dt * 1500;
    while (trail.isNotEmpty && left > 0) {
      final way = MazeLevel.center(trail.first) - position;
      if (way.length > left) {
        position += way.normalized() * left;
        return;
      }
      left -= way.length;
      position = MazeLevel.center(trail.removeFirst());
    }
    if (trail.isEmpty) onArrived();
  }
}
