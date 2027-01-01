import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';

import 'art.dart';
import 'levels.dart';
import 'pieces.dart';
import 'props.dart';
import 'scenes.dart';
import 'sound.dart';

/// A picture with its nominal size.
typedef Prop = (Painter painter, double w, double h);

/// Something standing in a scene; [y] is where it touches the ground.
typedef Placed = (Prop prop, double x, double y, double k);

/// [santa] is where Santa's middle is and how large he is; everything in
/// [things] with a lower base covers him. [crowd] fills the free places in
/// the rows [rows].
typedef SantaScene = ({
  Painter back,
  List<Placed> things,
  List<Prop> crowd,
  List<double> rows,
  Vector2 santa,
});

final Prop _tree = (tree, 600, 760);
final Prop _elfGreen = (elf, 240, 380);
final Prop _elfRed = (elfIn(red, white), 240, 380);
final Prop _elfBlue = (elfIn(blue, yellow), 240, 380);
final Prop _snowman = (snowman(), 300, 380);
final Prop _snowmanRed = (snowman(santaHat: true), 300, 380);
final Prop _deer = (reindeer, 300, 380);
final Prop _penguin = (penguin(), 200, 260);
final Prop _penguinRed = (scaled(penguin(santaHat: true), 1, 0, 30), 200, 320);
final Prop _kidRed = (kid(red, white), 220, 340);
final Prop _kidBlue = (kid(blue, yellow), 220, 340);
final Prop _kidPurple = (kid(purple, green), 220, 340);
final Prop _giftRed = (present(red), 150, 160);
final Prop _giftBlue = (present(blue), 150, 160);
final Prop _giftYellow = (present(yellow), 150, 160);
final Prop _sackRed = (sack(red), 280, 280);
final Prop _sackGreen = (sack(green), 280, 280);
final Prop _houseRed = (house(cream, red), 320, 330);
final Prop _houseBlue = (house(const Color(0xFFBFE3C7), blue), 320, 330);
final Prop _housePurple = (house(const Color(0xFFFFD9BF), purple), 320, 330);
const Prop _pile = (snowPile, 420, 220);
const Prop _lamp = (lamp, 100, 340);
const Prop _hay = (hay, 260, 170);
const Prop _sleigh = (sleigh, 560, 300);
const Prop _bench = (workbench, 460, 210);
const Prop _fort = (fort, 340, 260);
const Prop _chimney = (chimney, 200, 200);
const Prop _teddy = (teddy, 150, 160);
final Prop _toys = (shelf([ball, teddy, drum, car, rocket, bell]), 330, 300);
final Prop _sweets = (stall(red, [candyCane, gingerbread, apple]), 330, 330);
final Prop _gifts = (stall(green, [bell, star(60), heart]), 330, 330);
final Prop _hats = (
  stall(blue, [mitten(red), stocking(green), mitten(blue)]),
  330,
  330,
);

/// Large enough for tall tablets and wide phones, not only 1600 x 900.
const _everything = Rect.fromLTRB(-1010, -610, 1010, 610);

Painter _outdoor(Color sky, double horizon, {bool night = false}) => (c) {
  c.drawRect(_everything, Paint()..color = sky);
  sprinkle(c, 1600, -440, horizon, 60);
  if (night) scaled(moon, 1, 620, -360)(c);
  hill(c, -450, horizon - 70, 1500, const Color(0xFFD5E6F6));
  hill(c, 480, horizon - 50, 1600, const Color(0xFFE3F0FB));
  ground(c, horizon + 40, snowColor);
};

void _indoor(Canvas c, Color wall, Color floor) {
  c.drawRect(_everything, Paint()..color = wall);
  ground(c, -90, floor);
  for (var y = -20.0; y < 610; y += 90) {
    c.drawLine(
      Offset(-1010, y),
      Offset(1010, y),
      stroke(const Color(0x22000000), 5),
    );
  }
  lights(c, -640, 800, -420);
}

final santaScenes = <SantaScene>[
  // Forest
  (
    back: _outdoor(daySky, -170),
    things: [
      for (final (x, y, k) in [
        (330.0, 400.0, .4),
        (620.0, 380.0, .36),
        (1010.0, 390.0, .4),
        (1480.0, 420.0, .42),
        (170.0, 640.0, .44),
        (760.0, 650.0, .42),
        (1230.0, 700.0, .46),
        (480.0, 880.0, .42),
      ])
        (_tree, x, y, k),
      (_pile, 1450, 870, .6),
    ],
    crowd: [_deer, _elfRed, _snowman, _elfGreen, _snowmanRed, _penguin],
    rows: [410, 560, 710, 865],
    santa: Vector2(1330, 590),
  ),
  // Workshop
  (
    back: (c) => _indoor(c, const Color(0xFFFFE2B8), const Color(0xFFD9A877)),
    things: [
      (_toys, 330, 350, .8),
      (_toys, 700, 350, .8),
      (_toys, 1330, 350, .8),
      (_bench, 420, 620, .8),
      (_bench, 1100, 640, .8),
      (_sackRed, 700, 850, .7),
      (_sackGreen, 210, 860, .65),
      (_giftBlue, 1500, 870, .8),
    ],
    crowd: [_elfGreen, _elfRed, _giftRed, _elfBlue, _teddy, _giftYellow],
    rows: [440, 580, 730, 870],
    santa: Vector2(610, 690),
  ),
  // Ice rink
  (
    back: (c) {
      _outdoor(const Color(0xFFBFE3F5), -210)(c);
      shape(c, oval(0, 120, 1480, 560), const Color(0xFFA9D8F2), line: 9);
      for (final (x, y) in [(-420.0, 60.0), (100.0, 220.0), (400.0, 20.0)]) {
        c.drawArc(
          Rect.fromCenter(center: Offset(x, y), width: 260, height: 90),
          .3,
          2,
          false,
          stroke(const Color(0xAAFFFFFF), 8),
        );
      }
      lights(c, -640, 800, -400);
    },
    things: [
      (_tree, 300, 330, .3),
      (_tree, 1500, 340, .32),
      (_houseRed, 760, 310, .6),
      (_snowmanRed, 170, 880, .5),
      (_pile, 1040, 880, .6),
      (_lamp, 1130, 330, .7),
    ],
    crowd: [_penguinRed, _kidBlue, _penguin, _kidRed, _elfGreen, _kidPurple],
    rows: [430, 650, 865],
    santa: Vector2(1080, 745),
  ),
  // Christmas market
  (
    back: (c) {
      _outdoor(nightSky, -180, night: true)(c);
      lights(c, -640, 560, -390);
    },
    things: [
      (_sweets, 330, 400, .85),
      (_gifts, 720, 400, .85),
      (_hats, 1120, 400, .85),
      (_houseBlue, 1450, 370, .8),
      (_lamp, 530, 640, .8),
      (_lamp, 1290, 650, .8),
      (_sweets, 1000, 850, .75),
      (_tree, 190, 700, .36),
    ],
    crowd: [_kidRed, _elfGreen, _kidBlue, _snowmanRed, _kidPurple, _elfRed],
    rows: [530, 690, 865],
    santa: Vector2(1135, 640),
  ),
  // Stable
  (
    back: (c) {
      _indoor(c, const Color(0xFFC99264), const Color(0xFFEBD09A));
      for (var x = -1045.0; x < 1010; x += 95) {
        c.drawLine(
          Offset(x, -610),
          Offset(x, -94),
          stroke(const Color(0x33000000), 6),
        );
      }
    },
    things: [
      (_hay, 320, 360, .8),
      (_hay, 1420, 370, .9),
      (_hay, 880, 350, .7),
      (_hay, 480, 640, .8),
      (_hay, 1250, 860, .9),
      (_sleigh, 860, 640, .6),
      (_sackGreen, 180, 860, .6),
    ],
    crowd: [_deer, _elfRed, _deer, _elfGreen, _deer, _giftRed],
    rows: [430, 560, 710, 865],
    santa: Vector2(430, 490),
  ),
  // Living room
  (
    back: (c) {
      _indoor(c, const Color(0xFFFFDDB8), const Color(0xFFC99264));
      shape(c, box(-420, -370, 190, 190, 12), nightSky, line: 12);
      shape(c, oval(60, 250, 900, 240), const Color(0xFFE98B92), line: 6);
    },
    things: [
      ((fireplace, 360, 360), 780, 400, .85),
      (_tree, 1150, 540, .6),
      ((sofa, 300, 260), 420, 520, 1),
      (_toys, 1450, 390, .8),
      (_giftRed, 1050, 610, .9),
      (_giftBlue, 1270, 620, .9),
      ((sofa, 300, 260), 1380, 860, .9),
      (_teddy, 640, 860, .8),
    ],
    crowd: [_kidRed, _giftYellow, _elfRed, _kidBlue, _teddy, _snowmanRed],
    rows: [560, 710, 865],
    santa: Vector2(1330, 610),
  ),
  // Sledding hill
  (
    back: (c) {
      _outdoor(daySky, -120)(c);
      c.drawPath(
        Path()
          ..moveTo(-1010, -230)
          ..quadraticBezierTo(-200, -240, 100, 60)
          ..quadraticBezierTo(400, 260, 1010, 240)
          ..lineTo(1010, 610)
          ..lineTo(-1010, 610)
          ..close(),
        Paint()..color = white,
      );
    },
    things: [
      (_tree, 260, 400, .32),
      (_tree, 1190, 420, .4),
      (_tree, 1480, 470, .44),
      ((sled(red), 260, 110), 560, 470, .8),
      ((sled(blue), 260, 110), 880, 640, .8),
      ((sled(green), 260, 110), 1330, 780, .8),
      (_pile, 330, 720, .6),
      (_pile, 760, 880, .6),
      (_houseRed, 900, 330, .5),
    ],
    crowd: [_kidRed, _kidBlue, _penguinRed, _kidPurple, _snowman, _elfRed],
    rows: [430, 580, 730, 870],
    santa: Vector2(300, 590),
  ),
  // Rooftops
  (
    back: (c) {
      c.drawRect(_everything, Paint()..color = nightSky);
      sprinkle(c, 1600, -440, 200, 90);
      scaled(moon, 1.1, 640, -350)(c);
      ground(c, 380, snowColor);
    },
    things: [
      (_houseRed, 300, 520, 1.05),
      (_houseBlue, 680, 480, 1.05),
      (_housePurple, 1060, 520, 1.05),
      (_houseRed, 1420, 490, 1.05),
      (_chimney, 490, 640, .9),
      (_chimney, 1250, 630, .9),
      (_houseBlue, 230, 880, .95),
      // Peeking from behind the roofs and out of a chimney.
      (_elfGreen, 200, 270, .4),
      (_snowmanRed, 575, 235, .4),
      (_penguin, 800, 225, .5),
      (_deer, 960, 265, .42),
      (_elfRed, 1170, 265, .4),
      (_kidBlue, 1320, 235, .42),
      (_giftYellow, 490, 482, .7),
      (_housePurple, 860, 880, 1),
      (_houseBlue, 1330, 885, .85),
    ],
    crowd: [_elfRed, _penguinRed, _elfGreen, _giftRed, _snowmanRed, _deer],
    rows: [560, 710, 870],
    santa: Vector2(1240, 440),
  ),
  // Railway station
  (
    back: (c) {
      _outdoor(const Color(0xFFFFD9C2), -190)(c);
      for (var x = -1000.0; x < 1010; x += 60) {
        c.drawLine(Offset(x, 70), Offset(x, 98), stroke(wood, 16));
      }
      c.drawLine(
        const Offset(-1010, 78),
        const Offset(1010, 78),
        stroke(ink, 10),
      );
    },
    things: [
      (_houseRed, 330, 330, .75),
      (_houseBlue, 1450, 330, .75),
      ((train, 340, 260), 1260, 520, 1),
      ((wagon(blue), 280, 220), 950, 520, 1),
      ((wagon(red), 280, 220), 660, 520, 1),
      ((wagon(green), 280, 220), 370, 520, 1),
      (_lamp, 180, 720, .8),
      (_lamp, 1100, 730, .8),
      (_sackRed, 560, 870, .65),
      (_giftBlue, 1460, 870, .9),
    ],
    crowd: [_kidBlue, _elfRed, _giftRed, _kidRed, _penguin, _elfGreen],
    rows: [350, 660, 770, 875],
    santa: Vector2(800, 375),
  ),
  // Snowball fight
  (
    back: (c) {
      _outdoor(daySky, -180)(c);
      for (final (x, y) in [
        (-300.0, -120.0),
        (-60.0, -200.0),
        (190.0, -130.0),
        (330.0, 20.0),
        (-130.0, 60.0),
      ]) {
        scaled(snowball(18), 1, x, y)(c);
      }
    },
    things: [
      (_fort, 330, 520, .8),
      (_fort, 1280, 540, .8),
      (_fort, 760, 780, .8),
      (_tree, 200, 390, .34),
      (_tree, 1480, 390, .36),
      (_tree, 860, 370, .3),
      (_pile, 1420, 870, .6),
      (_snowmanRed, 180, 870, .55),
    ],
    crowd: [_kidRed, _snowman, _kidBlue, _elfRed, _penguinRed, _kidPurple],
    rows: [430, 590, 720, 865],
    santa: Vector2(920, 640),
  ),
];

/// Taps anywhere in the scene make the thing under the finger hop.
class _Scene extends PositionComponent with Touchable {
  _Scene(this.things)
    : super(
        position: Vector2(800, 450),
        size: Vector2(1600, 900),
        anchor: Anchor.center,
      );

  final List<Pic> things;

  @override
  void down(Vector2 p) {
    final hit = things.reversed.where((t) => t.containsPoint(p)).firstOrNull;
    if (hit == null || hit.children.whereType<Effect>().isNotEmpty) return;
    hit.hop();
    Sound.play('pop');
  }
}

/// Lies above the things covering Santa, so a touch near him always counts.
class _SantaTouch extends PositionComponent with Touchable {
  _SantaTouch(Vector2 at, this.onTap)
    : super(
        position: at,
        size: Vector2(150, 170),
        anchor: Anchor.center,
        priority: 40,
      );

  final void Function() onTap;

  @override
  void down(Vector2 p) => onTap();
}

class FindSanta extends Level {
  FindSanta(this.scene);

  final SantaScene scene;
  static const santaScale = .46;
  late final List<Placed> things = _arrange();

  late final Pic _santa = Pic(
    recorded(santa),
    300,
    400,
    x: scene.santa.x,
    y: scene.santa.y,
    k: santaScale,
  );

  // Searching is the game here, so the hand waits much longer.
  @override
  double get hintDelay => 20;
  @override
  double get firstHint => 20;

  double get _santaBase => scene.santa.y + 200 * santaScale;

  /// The scene's own things plus a crowd in the free places, far ones first.
  List<Placed> _arrange() {
    final random = Random(scene.santa.x.toInt());
    final all = [...scene.things];
    final middle = scene.santa.toOffset();
    var next = 0;
    for (final row in scene.rows) {
      for (var x = 250.0; x < 1560; x += 128) {
        final prop = scene.crowd[next % scene.crowd.length];
        final k = prop.$3 < 200
            ? .6
            : 155 / prop.$3 + random.nextDouble() * .05;
        final at = (
          prop,
          x + random.nextDouble() * 36 - 18,
          row + random.nextDouble() * 24 - 12,
          k,
        );
        final area = boundsOf(at);
        final hidesSanta = area.overlaps(
          Rect.fromCenter(center: middle, width: 170, height: 210),
        );
        // Things already there may be touched, but not covered.
        final taken = all.any(
          (t) => boundsOf(t).deflate(34).overlaps(area.deflate(26)),
        );
        if (hidesSanta || taken) continue;
        all.add(at);
        next++;
      }
    }
    return all..sort((a, b) => a.$3.compareTo(b.$3));
  }

  static Rect boundsOf(Placed t) {
    final (prop, x, base, k) = t;
    return Rect.fromLTWH(
      x - prop.$2 * k / 2,
      base - prop.$3 * k,
      prop.$2 * k,
      prop.$3 * k,
    );
  }

  /// Without Santa: a thumbnail must not give him away.
  @override
  Painter get picture => preview((draw) => draw);

  @override
  Painter preview(Painter Function(Painter) reuse) =>
      framed(1600, 900, white, (c) {
        scene.back(c);
        for (final (prop, x, base, k) in things) {
          scaled(reuse(prop.$1), k, x - 800, base - prop.$3 * k / 2 - 450)(c);
        }
      });
  @override
  Size get pictureSize => const Size(1600, 900);

  @override
  void build() {
    final size = _everything.size;
    add(
      Pic(
        bitmap(scene.back, size.width, size.height, 1.2),
        size.width,
        size.height,
        x: 800,
        y: 450,
      ),
    );
    final images = <Painter, Painter>{};
    final pics = <Pic>[];
    final santaIndex = things.takeWhile((t) => t.$3 <= _santaBase).length;
    for (final (prop, x, base, k) in things) {
      final (painter, w, h) = prop;
      if (pics.length == santaIndex) {
        add(_santa);
      }
      final pic = Pic(
        images.putIfAbsent(painter, () => bitmap(painter, w + 20, h + 20, 1)),
        w,
        h,
        x: x,
        y: base - h * k / 2,
        k: k,
      );
      pics.add(pic);
      add(pic);
    }
    if (_santa.parent == null) add(_santa);
    add(_Scene(pics));
    add(_SantaTouch(scene.santa, finish));
  }

  @override
  void celebrate() {
    _santa.priority = 50;
    _santa.add(
      ScaleEffect.to(Vector2.all(1.9), EffectController(duration: .4)),
    );
    _santa.add(
      MoveEffect.to(
        Vector2(scene.santa.x.clamp(250, 1350), scene.santa.y.clamp(250, 640)),
        EffectController(duration: .4),
        onComplete: _santa.hop,
      ),
    );
  }

  @override
  Hint? nextHint() => done ? null : (scene.santa, null);
}
