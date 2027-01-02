import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/game.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

import 'art.dart';
import 'sound.dart';

/// Smallest touch target in world units: about 2 cm on an 11" tablet.
const minTouch = 140.0;

/// Something a finger can press. The game sends each finger separately.
mixin Touchable on PositionComponent {
  bool get touchable => true;
  void down(Vector2 p) {}
  void move(Vector2 p) {}
  void up() {}
}

/// A picture of nominal size [w] x [h], drawn [k] times larger.
class Pic extends PositionComponent {
  Pic(
    this.painter,
    double w,
    double h, {
    double x = 0,
    double y = 0,
    this.k = 1,
    super.priority,
  }) : super(
         size: Vector2(w * k, h * k),
         position: Vector2(x, y),
         anchor: Anchor.center,
       );

  Painter painter;
  final double k;

  @override
  void render(Canvas canvas) {
    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    canvas.scale(k);
    painter(canvas);
    canvas.restore();
  }

  /// Grows from nothing to full size after [delay] seconds.
  void popIn(double delay, {void Function()? onDone}) {
    scale = Vector2.zero();
    add(
      ScaleEffect.to(
        Vector2.all(1),
        EffectController(
          duration: .35,
          startDelay: delay,
          curve: Curves.easeOutBack,
        ),
        onComplete: onDone,
      ),
    );
  }

  /// Squashes and jumps once, as an answer to a tap.
  void press() {
    children.whereType<ScaleEffect>().toList().forEach(
      (e) => e.removeFromParent(),
    );
    add(
      SequenceEffect([
        ScaleEffect.to(Vector2(1.15, .8), EffectController(duration: .1)),
        ScaleEffect.to(Vector2.all(1), EffectController(duration: .15)),
      ]),
    );
    add(
      MoveEffect.by(
        Vector2(0, -25),
        EffectController(duration: .1, reverseDuration: .15),
      ),
    );
  }

  void hop() => add(
    MoveEffect.by(
      Vector2(0, -30),
      EffectController(
        duration: .16,
        reverseDuration: .16,
        repeatCount: 2,
        curve: Curves.easeOut,
      ),
    ),
  );
}

class TapPic extends Pic with Touchable {
  TapPic(
    super.painter,
    super.w,
    super.h, {
    required this.onTap,
    super.x,
    super.y,
    super.k,
    super.priority,
  });

  final void Function() onTap;

  // Flame says that a component of scale 0 contains every point.
  @override
  bool get touchable => scale.x > .5;

  @override
  void down(Vector2 p) => onTap();
}

/// Green button with a tick: "I am done".
TapPic tickButton(void Function() onTap, double x, double y) => TapPic(
  (c) {
    shape(c, circle(0, 0, 66), green, line: 9);
    c.drawPath(
      Path()
        ..moveTo(-30, 2)
        ..lineTo(-8, 26)
        ..lineTo(32, -24),
      stroke(white, 17),
    );
  },
  minTouch,
  minTouch,
  x: x,
  y: y,
  priority: 60,
  onTap: onTap,
);

/// A place where items whose key equals [key] can be dropped.
class Spot {
  Spot(
    this.key,
    double x,
    double y, {
    this.radius = 190,
    this.capacity = 1,
    this.itemScale = 1,
    this.priority = 5,
  }) : pos = Vector2(x, y);

  final Object key;
  final Vector2 pos;
  final double radius;
  final int capacity;
  final double itemScale;
  final int priority;
  int used = 0;

  bool get isFull => used >= capacity;
  bool reaches(Vector2 p) => p.distanceTo(pos) <= radius;

  /// Where an item dropped at [p] comes to rest.
  Vector2 rest(Vector2 p) => pos.clone();

  Vector2 get hintPoint => pos;
}

class Item extends Pic with Touchable {
  Item(
    super.painter,
    super.w,
    super.h, {
    required this.itemKey,
    required this.onDrop,
    super.x,
    super.y,
    super.k,
    this.trayScale = 1,
    this.movable = false,
  }) : super(priority: 10) {
    home = position.clone();
    _rest.setFrom(position);
    scale = Vector2.all(trayScale);
  }

  final Object itemKey;
  final void Function(Item) onDrop;
  final double trayScale;
  late final Vector2 home;
  Spot? spot;

  /// Whether it can still be picked up once it is in its place.
  bool movable;
  final _grab = Vector2.zero();

  /// How far a finger may wobble and still mean a tap.
  static const _slop = 20.0;
  final _touch = Vector2.zero();
  bool _dragged = false;
  Spot? _was;

  /// Where it was last sent, which it may not have reached yet.
  final _rest = Vector2.zero();

  @override
  bool get touchable => movable || spot == null;

  @override
  void down(Vector2 p) {
    _touch.setFrom(p);
    _dragged = false;
    _was = spot;
    spot?.used--;
    spot = null;
    _stopEffects();
    scale = Vector2.all(1);
    priority = 50;
    // Lifted a little so the finger does not cover it.
    _grab.setFrom(position - p + Vector2(0, -30));
    move(p);
    Sound.play('pop');
  }

  @override
  void move(Vector2 p) {
    _dragged = _dragged || p.distanceTo(_touch) > _slop;
    position = p + _grab;
    position.clamp(Vector2(60, 60), Vector2(1540, 840));
  }

  @override
  void up() {
    if (_dragged || !movable) return onDrop(this);
    // A tap leaves a movable item where it was.
    spot = _was;
    spot?.used++;
    settle(_rest.clone(), spot?.itemScale ?? trayScale, spot?.priority ?? 10);
    tapped();
  }

  void tapped() {}

  void settle(Vector2 to, double toScale, int newPriority) {
    _stopEffects();
    _rest.setFrom(to);
    priority = newPriority;
    final time = EffectController(duration: .25, curve: Curves.easeOut);
    add(MoveEffect.to(to, time));
    add(ScaleEffect.to(Vector2.all(toScale), EffectController(duration: .25)));
  }

  void _stopEffects() => children.whereType<Effect>().toList().forEach(
    (e) => e.removeFromParent(),
  );
}

/// Round button that works only after being held for one second.
class HoldButton extends Pic with Touchable {
  HoldButton(this.onHeld, {super.x, super.y})
    : super(_paint, minTouch, minTouch, priority: 80);

  final void Function() onHeld;
  bool _held = false;
  double _time = 0;

  static void _paint(Canvas c) {
    shape(c, circle(0, 0, 56), white);
    shape(
      c,
      poly(const [Offset(-36, 0), Offset(0, -34), Offset(36, 0)]),
      red,
      line: 6,
    );
    shape(c, box(-24, 0, 48, 30, 4), yellow, line: 6);
  }

  @override
  void down(Vector2 p) => _held = true;

  @override
  void up() {
    _held = false;
    _time = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!_held) return;
    _time += dt;
    if (_time >= 1) {
      up();
      onHeld();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.drawArc(
      Rect.fromCircle(center: (size / 2).toOffset(), radius: 62),
      -pi / 2,
      2 * pi * _time,
      false,
      stroke(green, 14),
    );
  }
}

/// Shows the next move twice, then disappears.
class Hand extends PositionComponent {
  Hand(this.from, this.to) : super(position: from.clone(), priority: 90);

  final Vector2 from;
  final Vector2? to;
  double _t = 0;
  static const _period = 1.8;

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    if (_t >= _period * 2) {
      removeFromParent();
      return;
    }
    final phase = (_t % _period) / _period;
    if (to case final to?) {
      final k = Curves.easeInOut.transform(((phase - .15) / .7).clamp(0, 1));
      position = from + (to - from) * k;
    } else {
      scale = Vector2.all(1 + .18 * sin(phase * 4 * pi));
    }
  }

  @override
  void render(Canvas canvas) => hand(canvas);
}

class Background extends Component with HasVisibility {
  Background() : super(priority: -10);

  static const _all = Rect.fromLTWH(-1000, -1000, 3600, 2900);
  final _sky = Paint()
    ..shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFA9D8F2), Color(0xFFE6DDF7), Color(0xFFFFE9EE)],
    ).createShader(const Rect.fromLTWH(-1000, 0, 3600, 650));

  @override
  void render(Canvas canvas) {
    canvas.drawRect(_all, _sky);
    final far = Paint()..color = const Color(0xFFD5E6F6);
    canvas.drawPath(oval(200, 760, 1500, 520), far);
    canvas.drawPath(oval(1450, 780, 1700, 480), far);
    final near = Paint()..color = const Color(0xFFF4FAFF);
    canvas.drawPath(oval(800, 1000, 4200, 760), near);
    canvas.drawRect(const Rect.fromLTWH(-1000, 1000, 3600, 900), near);
  }
}

class Snow extends Component with HasVisibility {
  Snow() : super(priority: -5);

  final _random = Random();
  final _paint = Paint()..color = const Color(0xCCFFFFFF);
  late final _flakes = [
    for (var i = 0; i < 60; i++)
      (
        x: _random.nextDouble() * 2400 - 400,
        y: _random.nextDouble() * 1300,
        r: 4 + _random.nextDouble() * 7,
      ),
  ];
  double _t = 0;

  @override
  void update(double dt) => _t += dt;

  @override
  void render(Canvas canvas) {
    for (final f in _flakes) {
      final y = (f.y + _t * f.r * 9) % 1300 - 200;
      canvas.drawCircle(Offset(f.x + sin(_t + f.y) * 20, y), f.r, _paint);
    }
  }
}

/// A snowy cover whose round window closes on [at] and opens again.
class Iris extends Component with HasGameReference<FlameGame> {
  Iris(this.at, this.onCovered) : super(priority: 100);

  final Vector2 at;

  /// Called once, while nothing but snow is visible.
  final void Function() onCovered;

  // Closing waits for the tapped picture to jump.
  static const _wait = .25, _move = .35;
  final _paint = Paint()..color = const Color(0xFFF4FAFF);
  double _t = 0;
  bool _covered = false;

  @override
  void update(double dt) {
    // Loading a board can take one long frame; opening must still be seen.
    _t += min(dt, .05);
    if (!_covered && _t >= _wait + _move) {
      _covered = true;
      onCovered();
    }
    if (_t >= _wait + 2 * _move) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    if (_t < _wait) return;
    final view = game.camera.visibleWorldRect;
    final center = at.toOffset();
    final farthest = [
      view.topLeft,
      view.topRight,
      view.bottomLeft,
      view.bottomRight,
    ].map((corner) => (corner - center).distance).reduce(max);
    final open = ((_t - _wait - _move).abs() / _move).clamp(0.0, 1.0);
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(view.inflate(5))
        ..addOval(
          Rect.fromCircle(
            center: center,
            radius: farthest * Curves.easeInOut.transform(open),
          ),
        ),
      _paint,
    );
  }
}

class Confetti extends Component {
  Confetti() : super(priority: 95);

  final _random = Random();
  late final _bits = [
    for (var i = 0; i < 90; i++)
      (
        x: _random.nextDouble() * 1600,
        delay: _random.nextDouble() * 1.2,
        speed: 350 + _random.nextDouble() * 350,
        color: [red, green, blue, yellow, white][i % 5],
      ),
  ];
  double _t = 0;

  @override
  void update(double dt) => _t += dt;

  @override
  void render(Canvas canvas) {
    for (final b in _bits) {
      final t = _t - b.delay;
      if (t < 0) continue;
      canvas.save();
      canvas.translate(b.x + sin(t * 4 + b.speed) * 30, -100 + t * b.speed);
      canvas.rotate(t * 5 + b.speed);
      canvas.drawRect(
        const Rect.fromLTWH(-13, -8, 26, 16),
        Paint()..color = b.color,
      );
      canvas.restore();
    }
  }
}
