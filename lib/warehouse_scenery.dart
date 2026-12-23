import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import 'art.dart';
import 'game.dart';
import 'props.dart';
import 'scenes.dart';

/// The wall and the floor; they also cover the snow falling behind.
class WarehouseRoom extends Component with HasGameReference<ChristmasGame> {
  WarehouseRoom() : super(priority: -3);

  static const _floor = 150.0;
  static final _shelf = cached(
    shelf([ball, teddy, drum, car, rocket, bell]),
    340,
    310,
    1,
  );

  static void _window(Canvas c) {
    shape(c, box(-75, -50, 150, 100, 12), nightSky, line: 9);
    scaled(moon, .4, 34, -8)(c);
    c.drawLine(const Offset(0, -50), const Offset(0, 50), stroke(ink, 7));
  }

  @override
  void render(Canvas canvas) {
    final view = game.camera.visibleWorldRect.inflate(5);
    canvas.drawRect(view, Paint()..color = const Color(0xFFE3B98C));
    canvas.drawRect(
      Rect.fromLTRB(view.left, view.top, view.right, _floor),
      Paint()..color = const Color(0xFFFFE2B8),
    );
    canvas.drawLine(
      Offset(view.left, _floor),
      Offset(view.right, _floor),
      stroke(ink, 7),
    );
    for (final x in [-60.0, 330.0, 800.0, 1270.0, 1660.0]) {
      scaled(_shelf, .46, x, 78)(canvas);
    }
    for (final x in [565.0, 1035.0, 1465.0]) {
      scaled(_window, 1, x, 62)(canvas);
    }
  }
}

/// Elves busy in the background; they do not react to touch.
class WalkingElves extends Component with HasGameReference<ChristmasGame> {
  WalkingElves() : super(priority: -2);

  static final _walkers = [
    (from: .1, speed: 60.0, y: 95.0, look: elf, carries: true),
    (from: .3, speed: -45.0, y: 105.0, look: elfIn(red, green), carries: false),
    (
      from: .5,
      speed: 50.0,
      y: 112.0,
      look: elfIn(blue, yellow),
      carries: false,
    ),
    (
      from: .7,
      speed: -65.0,
      y: 118.0,
      look: elfIn(purple, yellow),
      carries: true,
    ),
    (from: .9, speed: 40.0, y: 100.0, look: elfIn(red, yellow), carries: false),
  ];

  // Yellow, so that nobody tries to put it in the sleigh.
  static final _pictures = [
    for (final w in _walkers)
      cached(
        (c) {
          w.look(c);
          if (w.carries) scaled(present(yellow), .95, 0, 80)(c);
        },
        260,
        420,
        1,
      ),
  ];

  double _t = 0;

  /// Who leaves the screen on one side comes back on the other.
  List<({double x, bool carries})> get elves {
    final view = game.camera.visibleWorldRect.inflate(60);
    return [
      for (final w in _walkers)
        (
          x: view.left + (w.from * view.width + w.speed * _t) % view.width,
          carries: w.carries,
        ),
    ];
  }

  @override
  void update(double dt) => _t += dt;

  @override
  void render(Canvas canvas) {
    for (final (i, e) in elves.indexed) {
      final step = _t * 6 + i;
      canvas.save();
      canvas.translate(e.x, _walkers[i].y - 5 * sin(step).abs());
      canvas.rotate(.05 * sin(step));
      canvas.scale(.36);
      _pictures[i](canvas);
      canvas.restore();
    }
  }
}
