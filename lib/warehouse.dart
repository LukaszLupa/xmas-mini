import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/animation.dart' show Curves;

import 'art.dart';
import 'art.dart' as art show sleigh;
import 'game.dart';
import 'levels.dart';
import 'pieces.dart';
import 'props.dart';
import 'sound.dart';
import 'warehouse_scenery.dart';

/// A present on its way from the machine to the zone behind the belt.
class Gift {
  Gift(this.at);

  /// How far it rode on the belt.
  double at;

  /// Its place in the zone; null while it is still on the belt.
  int? slot;
  bool held = false;
}

/// The rules of one production line.
class BeltLine {
  BeltLine(this.color, {required double first})
    : moved = first,
      gifts = [Gift(first)];

  static const capacity = 10, warnAt = 5;

  /// A new present every 7 seconds.
  static const length = 340.0, speed = 40.0, gap = 280.0;

  final Color color;
  final List<Gift> gifts;
  double moved;

  /// A present carried from the zone still keeps its place there.
  int get count => gifts.where((g) => g.slot != null).length;
  bool get full => count >= capacity;
  bool get warning => count >= warnAt;

  /// Returns the presents that have just fallen off the belt.
  List<Gift> update(double dt) {
    if (full) return const [];
    final step = speed * dt;
    final fallen = <Gift>[];
    for (final gift in gifts) {
      if (gift.held || gift.slot != null) continue;
      gift.at += step;
      if (gift.at < length) continue;
      _reserve(gift);
      fallen.add(gift);
    }
    final made = moved ~/ gap;
    moved += step;
    if (moved ~/ gap > made) gifts.add(Gift(moved % gap));
    return fallen;
  }

  void take(Gift gift) {
    gift.held = true;
    _reserve(gift);
  }

  void giveBack(Gift gift) {
    gift.held = false;
    _reserve(gift);
  }

  void deliver(Gift gift) => gifts.remove(gift);

  void _reserve(Gift gift) {
    if (gift.slot != null || full) return;
    final taken = {for (final g in gifts) g.slot};
    gift.slot = Iterable<int>.generate(capacity)
        .firstWhere((i) => !taken.contains(i));
  }
}

/// Dozens are on the screen at once, too many to draw shape by shape.
final _presents = {
  for (final color in [blue, red, green])
    color: cached(present(color), 160, 180),
};

class WarehouseLevel extends Level {
  static const beltLeft = 230.0;

  /// The same for a small and a big sleigh, so a child hits it easily.
  static const sleighArea = Rect.fromLTRB(1010, 300, 1580, 720);

  final lines = [
    BeltLine(blue, first: 40),
    BeltLine(red, first: 150),
    BeltLine(green, first: 260),
  ];
  final gifts = <GiftPic>[];
  final sleigh = SantaSleigh();
  late final TapPic sendButton;
  TapPic? tick;

  static double lineY(int line) => 270 + 230.0 * line;

  /// Two rows of five, slightly uneven like a real pile.
  static Vector2 slotAt(int line, int slot) {
    final row = slot ~/ 5;
    return Vector2(
      640 + 64.0 * (slot % 5) + 14 * row,
      lineY(line) - 46 + 92 * row + (slot * 7 % 11 - 5),
    );
  }

  // By then the first present lies in its zone.
  @override
  double get firstHint => 3;

  @override
  void build() {
    addAll([WarehouseRoom(), WalkingElves()]);
    for (final (i, line) in lines.indexed) {
      add(_LinePic(line, lineY(i)));
      add(_MachinePic(line, lineY(i)));
      _show(i, line.gifts.single);
    }
    add(sleigh);
    add(
      sendButton = TapPic(
        _sendIcon,
        minTouch,
        minTouch,
        x: 1180,
        y: 790,
        onTap: _send,
      ),
    );
  }

  static void _sendIcon(Canvas c) {
    shape(c, circle(0, 0, 66), yellow, line: 9);
    scaled(art.sleigh, .16, -3, 18)(c);
    final arrow = Path()
      ..moveTo(0, -8)
      ..lineTo(0, -44)
      ..moveTo(-17, -28)
      ..lineTo(0, -46)
      ..lineTo(17, -28);
    c.drawPath(arrow, stroke(ink, 18));
    c.drawPath(arrow, stroke(white, 9));
  }

  GiftPic _show(int line, Gift gift) {
    final pic = GiftPic(this, line, gift);
    gifts.add(pic);
    add(pic);
    return pic;
  }

  @override
  void update(double dt) {
    super.update(dt);
    for (final (i, line) in lines.indexed) {
      final last = line.gifts.lastOrNull;
      final fallen = line.update(dt);
      final made = line.gifts.lastOrNull;
      if (made != null && made != last) _show(i, made).popIn(0);
      for (final pic in gifts.where((g) => g.line == line)) {
        if (fallen.contains(pic.gift)) {
          pic.fall();
        } else {
          pic.ride();
        }
      }
    }
  }

  void drop(GiftPic pic) {
    final p = pic.position;
    if (done || !sleigh.home || !sleighArea.contains(p.toOffset())) {
      pic.line.giveBack(pic.gift);
      pic.settle(pic.place, 1, pic.depth);
      Sound.play('boop');
      return;
    }
    pic.line.deliver(pic.gift);
    gifts.remove(pic);
    pic.removeFromParent();
    sleigh.put(pic.line.color);
    Sound.play('chime');
  }

  void _send() {
    if (done || !sleigh.home) return;
    if (sleigh.load.isEmpty) {
      sleigh.hop();
      Sound.play('pop');
      return;
    }
    Sound.play('chime');
    sleigh.send(() {
      if (tick == null) add(tick = tickButton(finish, 1420, 790));
    });
  }

  @override
  Hint? nextHint() {
    if (tick case final tick?) return (tick.position, null);
    if (!sleigh.home) return null;
    if (sleigh.load.length >= 3) return (sendButton.position, null);
    final pic = gifts
        .where((g) => g.gift.slot != null && !g.gift.held)
        .firstOrNull;
    return pic == null ? null : (pic.position, Vector2(1290, 560));
  }
}

class GiftPic extends Item {
  GiftPic(this.level, this.row, this.gift)
    : super(
        scaled(_presents[level.lines[row].color]!, .58),
        minTouch,
        minTouch,
        itemKey: level.lines[row].color,
        onDrop: (item) => level.drop(item as GiftPic),
      ) {
    position = place;
  }

  final WarehouseLevel level;
  final int row;
  final Gift gift;

  BeltLine get line => level.lines[row];

  /// Where it lies or rides when nobody holds it.
  Vector2 get place => switch (gift.slot) {
    null => Vector2(
      WarehouseLevel.beltLeft + gift.at,
      WarehouseLevel.lineY(row) - 8,
    ),
    final slot => WarehouseLevel.slotAt(row, slot),
  };

  int get depth => (gift.slot ?? 0) < 5 ? 10 : 11;

  bool _covers(Vector2 p) => super.containsPoint(p);

  // In a pile the touch areas overlap: the finger takes the nearest present.
  @override
  bool containsPoint(Vector2 point) =>
      _covers(point) &&
      level.gifts
          .where((g) => g._covers(point))
          .every(
            (g) =>
                position.distanceToSquared(point) <=
                g.position.distanceToSquared(point),
          );

  @override
  bool get touchable => scale.x > .5;

  @override
  void down(Vector2 p) {
    line.take(gift);
    super.down(p);
  }

  void ride() {
    if (gift.held || gift.slot != null) return;
    if (children.whereType<MoveEffect>().isEmpty) position = place;
  }

  /// Off the end of the belt in an arc, with one small bounce.
  void fall() {
    final to = place;
    priority = depth;
    add(
      SequenceEffect([
        MoveAlongPathEffect(
          Path()
            ..moveTo(position.x, position.y)
            ..quadraticBezierTo(to.x, position.y - 70, to.x, to.y),
          EffectController(duration: .45, curve: Curves.easeIn),
          absolute: true,
        ),
        MoveEffect.by(
          Vector2(0, -18),
          EffectController(
            duration: .1,
            reverseDuration: .1,
            curve: Curves.easeOut,
          ),
        ),
      ]),
    );
  }
}

/// The belt and the zone with a white line around it.
class _LinePic extends Component {
  _LinePic(this.line, this.y);

  final BeltLine line;
  final double y;

  @override
  void render(Canvas canvas) {
    final zone = box(585, y - 100, 375, 200, 22);
    canvas.drawPath(zone, Paint()..color = const Color(0x33FFFFFF));
    canvas.drawPath(zone, stroke(white, 9));
    final belt = box(200, y + 32, 370, 44, 22);
    shape(canvas, belt, grey);
    canvas.save();
    canvas.clipPath(belt);
    for (var x = 200 + line.moved % 40 - 40; x < 580; x += 40) {
      canvas.drawLine(
        Offset(x, y + 32),
        Offset(x + 14, y + 76),
        stroke(line.color, 9),
      );
    }
    canvas.restore();
    canvas.drawPath(belt, stroke(ink, 7));
  }
}

/// Its lamp blinks when many presents wait in the zone.
class _MachinePic extends Component {
  // In front of the presents, which come out from inside.
  _MachinePic(this.line, this.y) : super(priority: 12);

  final BeltLine line;
  final double y;
  double _t = 0;

  @override
  void update(double dt) => _t = line.warning ? _t + dt : 0;

  @override
  void render(Canvas canvas) {
    final lit = line.warning && lampLit(LampMode.blink, 0, _t);
    scaled(machine(line.color, lit: lit), 1, 140, y)(canvas);
  }
}

/// 180 x 180
Painter machine(Color color, {bool lit = false}) => (c) {
  if (lit) {
    c.drawPath(circle(0, -62, 48), Paint()..color = const Color(0x66FF5A5A));
  }
  shape(
    c,
    Path()
      ..moveTo(-24, -44)
      ..lineTo(-24, -62)
      ..arcToPoint(const Offset(24, -62), radius: const Radius.circular(24))
      ..lineTo(24, -44)
      ..close(),
    lit ? const Color(0xFFFF4040) : const Color(0xFF8C5A66),
  );
  shape(c, box(-84, -46, 168, 130, 20), color);
  shape(c, box(-62, -30, 124, 66, 14), cream, line: 6);
  face(c, 0, -6, gap: 24);
  for (final x in [-46.0, 0.0, 46.0]) {
    shape(c, circle(x, 60, 9), yellow, line: 5);
  }
};

/// Santa in his sleigh; it grows with every present.
class SantaSleigh extends Pic {
  SantaSleigh() : super(_nothing, 560, 400, priority: 15) {
    anchor = Anchor.bottomCenter;
    position = _stand.clone();
    scale = Vector2.all(_wanted);
    painter = _draw;
  }

  static const biggest = 15;
  static const _leave = 1.5, _away = 2.5, _land = 1.5;
  static final _stand = Vector2(1290, 690);

  final load = <Color>[];
  double? _t;
  void Function()? _onReturned;

  bool get home => _t == null;
  double get _wanted => .5 + .5 * min(load.length, biggest) / biggest;

  static void _nothing(Canvas c) {}

  void put(Color color) => load.add(color);

  void send(void Function() onReturned) {
    _t = 0;
    _onReturned = onReturned;
  }

  void _draw(Canvas c) {
    c.translate(0, 62);
    scaled(santa, .75, -95, -105)(c);
    // From the top, so that lower presents stand in front.
    for (var i = min(load.length, biggest) - 1; i >= 0; i--) {
      scaled(
        _presents[load[i]]!,
        .42,
        -5 + 42.0 * (i % 4),
        -52 - 36.0 * (i ~/ 4),
      )(c);
    }
    art.sleigh(c);
  }

  @override
  void update(double dt) {
    super.update(dt);
    final rest = _wanted - scale.x;
    scale = Vector2.all(
      rest.abs() < .001 ? _wanted : scale.x + rest * min(1, dt * 10),
    );
    if (_t case final before?) _fly(before, before + dt);
  }

  void _fly(double before, double t) {
    _t = t;
    final view = (findGame()! as ChristmasGame).camera.visibleWorldRect;
    if (t < _leave) {
      final p = pow(t / _leave, 2).toDouble();
      position.setValues(
        _stand.x + (view.right + 300 - _stand.x) * p,
        _stand.y - 500 * p,
      );
      return;
    }
    if (before < _leave) {
      load.clear();
      scale = Vector2.all(_wanted);
    }
    final p = ((t - _leave - _away) / _land).clamp(0.0, 1.0);
    final left = pow(1 - p, 2).toDouble();
    position.setValues(
      _stand.x - 300 * left,
      _stand.y - (_stand.y - view.top + 20) * left,
    );
    if (p < 1) return;
    _t = null;
    _onReturned!();
  }
}
