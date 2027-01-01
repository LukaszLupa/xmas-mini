import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import 'art.dart';
import 'game.dart';
import 'levels.dart';
import 'props.dart';

/// Strings of blinking lights in two random corners of the screen.
class Garlands extends Component
    with HasGameReference<ChristmasGame>, SceneArt {
  Garlands() : super(priority: -1);

  final List<(bool right, bool bottom)> corners = ([
    (false, false),
    (true, false),
    (false, true),
    (true, true),
  ]..shuffle()).sublist(2);
  double _t = 0;

  late final _lights = [
    for (final color in rainbow)
      (recorded(bulb(color, 0)), recorded(bulb(color, 1))),
  ];

  static const _swag = 160.0;

  /// Three swags along the top edge and two along the left one.
  static final _swags = [
    for (var i = 0; i < 3; i++)
      (Offset(i * _swag, 0), Offset((i + 1) * _swag, 0), const Offset(0, 90)),
    for (var i = 0; i < 2; i++)
      (Offset(0, i * _swag), Offset(0, (i + 1) * _swag), const Offset(90, 0)),
  ];

  static final _line = () {
    final line = Path();
    for (final (from, to, sag) in _swags) {
      final low = (from + to) / 2 + sag;
      line
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo(low.dx, low.dy, to.dx, to.dy);
    }
    return line;
  }();

  // The side string skips its first bulb, which would cover the top one's.
  static final _bulbs = [
    for (final (i, (from, to, sag)) in _swags.indexed)
      for (final k in i == 3 ? const [.5, .8] : const [.2, .5, .8])
        from + (to - from) * k + sag * (2 * k * (1 - k)),
  ];

  @override
  void update(double dt) => _t += dt;

  @override
  void render(Canvas canvas) {
    final view = game.camera.visibleWorldRect;
    for (final (right, bottom) in corners) {
      canvas.save();
      canvas.translate(
        right ? view.right : view.left,
        bottom ? view.bottom : view.top,
      );
      canvas.scale(right ? -1 : 1, bottom ? -1 : 1);
      canvas.drawPath(_line, stroke(green, 16));
      canvas.drawPath(_line, stroke(ink, 5));
      for (final (i, at) in _bulbs.indexed) {
        final (off, on) = _lights[i % _lights.length];
        final light = lampLit(LampMode.alternate, i, _t) ? on : off;
        scaled(light, .32, at.dx, at.dy)(canvas);
      }
      canvas.restore();
    }
  }
}

/// Christmas trees standing in the snow behind the icons.
class Trees extends Component {
  Trees() : super(priority: -2);

  static final _tree = cached(tree, 620, 780, 1);

  // The outermost ones show only on screens wider than 16:9.
  static const _places = [
    (595.0, 590.0, .36),
    (1135.0, 600.0, .36),
    (1430.0, 600.0, .7),
    (-130.0, 640.0, .5),
    (1740.0, 650.0, .55),
    (325.0, 690.0, .4),
    (20.0, 700.0, .38),
    (865.0, 700.0, .42),
    (1560.0, 730.0, .42),
  ];

  @override
  void render(Canvas canvas) {
    for (final (x, y, k) in _places) {
      scaled(_tree, k, x, y)(canvas);
    }
  }
}

/// Santa's sleigh; every now and then it crosses the screen in an arc.
class SantaFlight extends PositionComponent
    with HasGameReference<ChristmasGame> {
  SantaFlight() : super(priority: -1);

  static const _flight = 6.0;
  static final _picture = scaled(
    cached(
      (c) {
        c.drawLine(
          const Offset(-20, -20),
          const Offset(130, 20),
          stroke(ink, 9),
        );
        scaled(santa, .72, -165, -105)(c);
        scaled(sack(green), .45, -248, -60)(c);
        scaled(sleigh, .72, -142, -15)(c);
        scaled(reindeer, .75, 190, -40)(c);
      },
      720,
      540,
      1,
    ),
    .6,
  );

  /// Seconds since take-off; negative while waiting.
  double _t = -4;

  bool get flying => _t >= 0;

  @override
  void update(double dt) {
    _t += dt;
    if (_t >= _flight) _t = -15 - Random().nextDouble() * 10;
    if (!flying) return;
    final view = game.camera.visibleWorldRect;
    final p = _t / _flight;
    final way = view.width + 500;
    position.setValues(view.left - 250 + way * p, 380 - 230 * sin(pi * p));
    angle = atan2(-230 * pi * cos(pi * p), way);
  }

  @override
  void render(Canvas canvas) {
    if (flying) _picture(canvas);
  }
}
