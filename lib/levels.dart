import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/animation.dart' show Curves;

import 'art.dart';
import 'coloring.dart';
import 'find_santa.dart';
import 'game.dart';
import 'maze.dart';
import 'pieces.dart';
import 'props.dart';
import 'railway.dart';
import 'scenes.dart';
import 'sound.dart';
import 'stickers.dart';
import 'warehouse.dart';

/// Every level with its boards; more than one means the child picks a board.
final levels = <List<Level Function()>>[
  [WakeSnowmen.new],
  [DressTree.new],
  [Shadows.new],
  [ElfSacks.new],
  [BuildSnowman.new],
  [FeedReindeer.new],
  [HideAndSeek.new],
  [Pairs.new],
  [SleighPattern.new],
  [for (final p in coloringPictures) () => Coloring(p)],
  [for (final b in stickerBoards) () => Stickers(b)],
  [MazeLevel.new],
  [
    Jigsaw.new,
    () => Jigsaw(snowmanPicture),
    () => Jigsaw(rudolfPicture),
    () => Jigsaw(elfPicture, 3, 2),
    () => Jigsaw(sleighPicture, 3, 2),
    () => Jigsaw(cottagePicture, 3, 3),
    () => Jigsaw(penguinPicture, 3, 3),
  ],
  [for (final s in santaScenes) () => FindSanta(s)],
  [TrainLevel.new],
  [WarehouseLevel.new],
];

/// The next correct move: where to touch and, for a drag, where to drop.
typedef Hint = (Vector2 from, Vector2? to);

abstract class Level extends Component
    with HasGameReference<ChristmasGame>, SceneArt {
  int index = 0;
  bool done = false;
  final items = <Item>[];
  final spots = <Spot>[];

  late double _idle = hintDelay - firstHint;
  Hand? _hand;

  /// Time to admire the result before going back to the map.
  double get finishTime => 3;

  /// Seconds without a touch before the hand appears.
  double get hintDelay => 6;
  double get firstHint => 1;

  /// What the board picker shows; used only by levels with several boards.
  Painter get picture => (_) {};
  Painter preview(Painter Function(Painter) reuse) => picture;
  Size get pictureSize => const Size(640, 640);

  void build();
  void celebrate() {}
  void placed(Item item, Spot spot) {}

  bool get complete => spots.every((s) => s.isFull);

  /// The level is [complete].
  void filled() => finish();

  /// Whether a dropped item now goes back to the tray.
  bool get closed => done;

  @override
  void onLoad() {
    build();
    add(HoldButton(game.showMap, x: 95, y: 95));
  }

  Hint? nextHint() {
    for (final item in items.where((i) => i.spot == null)) {
      for (final s in spots) {
        if (!s.isFull && s.key == item.itemKey) {
          return (item.position, s.hintPoint);
        }
      }
    }
    return null;
  }

  void touched() {
    _idle = 0;
    _hand?.removeFromParent();
    _hand = null;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (done || (_hand?.isMounted ?? false)) return;
    _idle += dt;
    if (_idle < hintDelay) return;
    _idle = 0;
    if (nextHint() case (final from, final to)?) {
      add(_hand = Hand(from.clone(), to?.clone()));
    }
  }

  Item addItem(
    Painter p,
    double w,
    double h,
    Object key,
    double x,
    double y, {
    double k = 1,
    double trayScale = 1,
    bool movable = false,
  }) {
    final item = Item(
      p,
      w,
      h,
      itemKey: key,
      onDrop: _drop,
      x: x,
      y: y,
      k: k,
      trayScale: trayScale,
      movable: movable,
    );
    items.add(item);
    add(item);
    return item;
  }

  void _drop(Item item) {
    final p = item.position;
    final open = spots
        .where((s) => !s.isFull && s.key == item.itemKey && s.reaches(p))
        .toList();
    if (closed || open.isEmpty) {
      item.settle(item.home, item.trayScale, 10);
      Sound.play('boop');
      return;
    }
    open.sort((a, b) => a.pos.distanceTo(p).compareTo(b.pos.distanceTo(p)));
    final spot = open.first;
    item.spot = spot;
    item.settle(spot.rest(p), spot.itemScale, spot.priority);
    spot.used++;
    Sound.play('chime');
    placed(item, spot);
    if (complete) filled();
  }

  void finish() {
    if (done) return;
    done = true;
    touched();
    celebrate();
    Sound.play('win');
    add(Confetti());
    add(
      TimerComponent(
        period: finishTime,
        removeOnFinish: true,
        onTick: () => game.completed(index),
      ),
    );
  }
}

class WakeSnowmen extends Level {
  final _asleep = <Pic>[];

  @override
  void build() {
    for (final x in [320.0, 800.0, 1280.0]) {
      late final TapPic man;
      man = TapPic(
        snowman(asleep: true),
        300,
        380,
        x: x,
        y: 540,
        k: 1.15,
        onTap: () {
          man.hop();
          if (!_asleep.remove(man)) {
            Sound.play('pop');
            return;
          }
          man.painter = snowman();
          Sound.play('chime');
          if (_asleep.isEmpty) finish();
        },
      );
      _asleep.add(man);
      add(man);
    }
  }

  @override
  Hint? nextHint() => _asleep.isEmpty ? null : (_asleep.first.position, null);
}

class _TreeSpot extends Spot {
  _TreeSpot(
    super.key,
    super.x,
    super.y, {
    super.capacity = 8,
    super.itemScale = .9,
    super.priority,
  });

  /// Where the hand shows to hang a bauble.
  static final hints = [
    Vector2(1000, 345),
    Vector2(1000, 445),
    Vector2(922, 490),
    Vector2(1078, 490),
    Vector2(922, 620),
    Vector2(1078, 620),
    Vector2(845, 665),
    Vector2(1155, 665),
  ];

  double _half(double y) => (y + 335) / 625 * 290;

  @override
  bool reaches(Vector2 p) {
    final d = p - pos;
    return d.y >= -360 && d.y <= 300 && d.x.abs() <= _half(d.y) + 50;
  }

  /// Right where the child let go.
  @override
  Vector2 rest(Vector2 p) => p.clone();
}

enum LampMode { steady, blink, alternate, chase }

/// Whether lamp [i] shines [t] seconds after [mode] was chosen. Nothing
/// flashes faster than once a second, which is safe for small children.
bool lampLit(LampMode mode, int i, double t) => switch (mode) {
  LampMode.steady => true,
  LampMode.blink => t % 2 < 1,
  LampMode.alternate => (t.floor() + i).isEven,
  LampMode.chase => (t / .5).floor() % rainbow.length == i,
};

/// A tree lamp: dragged like a bauble, while a tap gives it the next colour
/// of the rainbow.
class Lamp extends Item {
  Lamp(this.color, this.lit, {required super.onDrop, super.x, super.y})
    : super(
        bulb(rainbow[color], 1),
        minTouch,
        minTouch,
        itemKey: 'lamp',
        movable: true,
      );

  int color;

  /// Whether it shines while on the tree; in the tray it always does.
  final bool Function() lit;
  double _glow = 1;

  @override
  void tapped() {
    color = (color + 1) % rainbow.length;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final on = spot == null || lit();
    _glow = (_glow + (on ? dt : -dt) * 4).clamp(0, 1);
  }

  @override
  void render(Canvas canvas) {
    painter = bulb(rainbow[color], _glow);
    super.render(canvas);
  }
}

class DressTree extends Level {
  TapPic? _tick;
  final lamps = <Lamp>[];
  bool lightsOn = true;
  LampMode mode = LampMode.steady;
  double _time = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  void _toggleLights() {
    lightsOn = !lightsOn;
    Sound.play('pop');
  }

  /// Also switches the lamps on, so the child sees what changed.
  void _nextMode() {
    mode = LampMode.values[(mode.index + 1) % LampMode.values.length];
    lightsOn = true;
    _time = 0;
    Sound.play('pop');
  }

  void _powerIcon(Canvas c) {
    shape(c, circle(0, 0, 66), lightsOn ? yellow : const Color(0xFFB9BECB));
    shape(c, circle(0, 0, 48), white, line: 5);
    c.drawArc(
      const Rect.fromLTWH(-24, -20, 48, 48),
      -pi / 2 + .7,
      2 * pi - 1.4,
      false,
      stroke(ink, 9),
    );
    c.drawLine(const Offset(0, -30), const Offset(0, 0), stroke(ink, 9));
  }

  /// A different picture for each mode, as the child cannot read.
  void _modeIcon(Canvas c) {
    shape(c, circle(0, 0, 66), white);
    switch (mode) {
      case LampMode.steady:
        scaled(bulb(yellow, 1), .8)(c);
      case LampMode.blink:
        scaled(bulb(yellow, 1), .6)(c);
        for (var i = 0; i < 8; i++) {
          final a = i * pi / 4;
          c.drawLine(
            Offset.fromDirection(a, 42),
            Offset.fromDirection(a, 56),
            stroke(ink, 7),
          );
        }
      case LampMode.alternate:
        scaled(bulb(red, 1), .55, -25)(c);
        scaled(bulb(blue, 0), .55, 25)(c);
      case LampMode.chase:
        for (final (x, r, color) in [
          (-36.0, 10.0, red),
          (-8.0, 15.0, yellow),
          (30.0, 21.0, green),
        ]) {
          shape(c, circle(x, 0, r), color, line: 5);
        }
    }
  }

  @override
  void build() {
    add(Pic(tree, 600, 760, x: 1000, y: 465));
    // The baubles come first: only they are needed for the tick.
    spots.addAll([
      _TreeSpot('bauble', 1000, 465),
      _TreeSpot('lamp', 1000, 465, capacity: 7, itemScale: 1, priority: 6),
    ]);
    const colors = [...rainbow, Color(0xFFFF7BAC)];
    for (var i = 0; i < colors.length; i++) {
      addItem(
        bauble(colors[i]),
        170,
        180,
        'bauble',
        i.isEven ? 230 : 430,
        250 + 170.0 * (i ~/ 2),
        k: .92,
        movable: true,
      );
    }
    for (var i = 0; i < rainbow.length; i++) {
      final lamp = Lamp(
        i,
        () => lightsOn && lampLit(mode, i, _time),
        onDrop: _drop,
        x: i.isEven ? 1360 : 1500,
        y: 130 + 145.0 * (i ~/ 2),
      );
      lamps.add(lamp);
      add(lamp);
    }
    addAll([
      TapPic(
        _powerIcon,
        minTouch,
        minTouch,
        x: 1360,
        y: 730,
        onTap: _toggleLights,
      ),
      TapPic(_modeIcon, minTouch, minTouch, x: 1500, y: 730, onTap: _nextMode),
    ]);
  }

  // The child ends the level, so there is time to play with the tree.
  @override
  bool get complete => spots.first.isFull;

  // What is in the child's hand when the tick is tapped may still be hung.
  @override
  bool get closed => false;

  @override
  void filled() {
    if (_tick == null) add(_tick = tickButton(finish, 1500, 565));
  }

  @override
  Hint? nextHint() {
    if (_tick case final tick?) return (tick.position, null);
    final hung = items.where((i) => i.spot != null);
    final free = _TreeSpot.hints.firstWhere(
      (p) => hung.every((i) => i.position.distanceTo(p) >= 85),
      orElse: () => _TreeSpot.hints.first,
    );
    return (items.firstWhere((i) => i.spot == null).position, free);
  }

  @override
  void celebrate() {
    // Nothing may fly back to the tray during the confetti.
    for (final item in [...items, ...lamps]) {
      item.movable = false;
    }
    add(Pic(star(64), 130, 130, x: 1000, y: 120, priority: 20)..hop());
  }
}

class Shadows extends Level {
  @override
  void build() {
    const who = <(Painter, double)>[(santa, 400), (reindeer, 380), (elf, 380)];
    const order = [2, 0, 1];
    for (var i = 0; i < 3; i++) {
      final x = 370.0 + 440 * i;
      final (target, h) = who[i];
      add(Pic(recorded(silhouette(target)), 300, h, x: x, y: 250, k: .9));
      spots.add(Spot(i, x, 250));
      final (moving, h2) = who[order[i]];
      addItem(recorded(moving), 300, h2, order[i], x, 670, k: .9);
    }
  }
}

class _SackSpot extends Spot {
  _SackSpot(super.key, super.x, super.y)
    : super(radius: 250, capacity: 2, itemScale: .75, priority: 1);

  @override
  Vector2 rest(Vector2 p) => pos + Vector2(used == 0 ? -50 : 50, -165);
}

class ElfSacks extends Level {
  static const _colors = [red, yellow, blue];
  final _elves = <Color, Pic>{};

  @override
  void build() {
    for (var i = 0; i < 3; i++) {
      final x = 350.0 + 450 * i;
      add(_elves[_colors[i]] = Pic(elf, 240, 380, x: x, y: 475, priority: 0));
      add(Pic(sack(_colors[i]), 280, 280, x: x, y: 715, priority: 2));
      spots.add(_SackSpot(_colors[i], x, 715));
    }
    const order = [1, 0, 2, 0, 2, 1];
    for (var i = 0; i < 6; i++) {
      final color = _colors[order[i]];
      addItem(present(color), 160, 170, color, 290 + 215.0 * i, 170);
    }
  }

  @override
  void placed(Item item, Spot spot) => _elves[spot.key]!.hop();
}

class BuildSnowman extends Level {
  @override
  void build() {
    const parts = [
      (170.0, 685.0, 570.0, 640.0),
      (125.0, 435.0, 200.0, 680.0),
      (90.0, 255.0, 330.0, 330.0),
    ];
    for (final (r, spotY, x, y) in parts) {
      add(Pic(hole(r), 2 * r, 2 * r, x: 1120, y: spotY));
      spots.add(Spot(r, 1120, spotY, priority: 7 - r ~/ 40));
      addItem(snowball(r), 2 * r, 2 * r, r, x, y);
    }
  }

  @override
  void celebrate() => add(
    Pic(
      (c) {
        face(c, 0, -10);
        shape(
          c,
          poly(const [Offset(-4, 0), Offset(-4, 22), Offset(40, 14)]),
          const Color(0xFFFF9F45),
          line: 5,
        );
        snowmanHat(c, 0, -72);
        shape(c, box(-80, 72, 160, 32, 16), red);
        for (final y in [160.0, 220.0]) {
          c.drawPath(circle(0, y, 12), Paint()..color = ink);
        }
      },
      200,
      200,
      x: 1120,
      y: 255,
      priority: 20,
    ),
  );
}

class FeedReindeer extends Level {
  final _deer = <Pic>[];

  @override
  void build() {
    final deerArt = recorded(reindeer);
    final shadow = recorded(silhouette(carrot, const Color(0xFFB4BFDD)));
    for (var i = 0; i < 3; i++) {
      final x = 300.0 + 500 * i;
      final deer = Pic(deerArt, 300, 380, x: x, y: 290, k: .9);
      _deer.add(deer);
      add(deer);
      add(
        Pic(
          recorded((c) {
            shape(c, circle(0, 0, 40), blue, line: 6);
            text(c, '${i + 1}', 0, 0, 50, white);
          }),
          80,
          80,
          x: x + 150,
          y: 400,
        ),
      );
      for (var n = 0; n <= i; n++) {
        final cx = x + (n - i / 2) * 120;
        add(Pic(shadow, 90, 150, x: cx, y: 560));
        spots.add(Spot('carrot', cx, 560, radius: 170));
      }
    }
    for (var i = 0; i < 6; i++) {
      addItem(carrot, 150, 160, 'carrot', 300 + 200.0 * i, 770);
    }
  }

  @override
  void placed(Item item, Spot spot) =>
      _deer[((spot.pos.x - 50) / 500).floor()].hop();
}

class HideAndSeek extends Level {
  final _hidden = <Pic>[];

  @override
  void build() {
    void place(
      Painter cover,
      double w,
      double h,
      double k,
      Vector2 at,
      Vector2 peek,
      Vector2 out,
    ) {
      late final TapPic elfPic;
      late final TapPic coverPic;
      void find() {
        if (!_hidden.remove(elfPic)) {
          Sound.play('pop');
          if (elfPic.children.whereType<Effect>().isEmpty) elfPic.hop();
          return;
        }
        elfPic.priority = 3;
        elfPic.add(
          MoveEffect.to(
            out,
            EffectController(duration: .3, curve: Curves.easeOut),
          ),
        );
        Sound.play('chime');
        if (_hidden.isEmpty) finish();
      }

      elfPic = TapPic(elf, 240, 380, k: .75, x: peek.x, y: peek.y, onTap: find);
      coverPic = TapPic(
        cover,
        w,
        h,
        k: k,
        x: at.x,
        y: at.y,
        priority: 2,
        onTap: find,
      );
      _hidden.add(elfPic);
      addAll([elfPic, coverPic]);
    }

    place(
      tree,
      600,
      760,
      .65,
      Vector2(270, 480),
      Vector2(410, 590),
      Vector2(480, 590),
    );
    place(
      present(yellow),
      150,
      160,
      1.6,
      Vector2(720, 740),
      Vector2(700, 640),
      Vector2(720, 510),
    );
    place(
      snowPile,
      420,
      220,
      .9,
      Vector2(1010, 718),
      Vector2(1010, 660),
      Vector2(1010, 510),
    );
    place(
      tree,
      600,
      760,
      .75,
      Vector2(1370, 450),
      Vector2(1245, 590),
      Vector2(1180, 600),
    );
  }

  @override
  Hint? nextHint() => _hidden.isEmpty ? null : (_hidden.first.position, null);
}

class Jigsaw extends Level {
  Jigsaw([this.picture = santaPicture, this.cols = 2, this.rows = 2]);

  @override
  final Painter picture;
  final int cols;
  final int rows;

  static const _orders = {
    4: [3, 0, 2, 1],
    6: [4, 2, 0, 5, 3, 1],
    9: [5, 0, 7, 3, 8, 1, 6, 2, 4],
  };

  @override
  void build() {
    final image = bitmap(picture, 640, 640);
    final w = 640 / cols, h = 640 / rows;
    double left(int i) => -320 + w * (i % cols);
    double top(int i) => -320 + h * (i ~/ cols);
    add(
      Pic(
        (c) {
          shape(c, box(-336, -336, 672, 672, 20), white, line: 9);
          faded(image, .3)(c);
          for (var i = 1; i < cols; i++) {
            c.drawLine(
              Offset(left(i), -320),
              Offset(left(i), 320),
              stroke(white, 6),
            );
          }
          for (var i = 1; i < rows; i++) {
            final y = top(i * cols);
            c.drawLine(Offset(-320, y), Offset(320, y), stroke(white, 6));
          }
        },
        672,
        672,
        x: 1140,
        y: 460,
      ),
    );
    final order = _orders[cols * rows]!;
    for (var i = 0; i < order.length; i++) {
      spots.add(Spot(i, 1140 + left(i) + w / 2, 460 + top(i) + h / 2));
      final piece = order[i];
      addItem(
        (c) {
          final area = Rect.fromCenter(
            center: Offset.zero,
            width: w,
            height: h,
          );
          c.save();
          c.clipRect(area);
          c.translate(-left(piece) - w / 2, -top(piece) - h / 2);
          image(c);
          c.restore();
          c.drawRect(area.deflate(2), stroke(ink, 5));
        },
        w,
        h,
        piece,
        cols == 2 ? 220 + 300.0 * (i % 2) : 170 + 205.0 * (i % 3),
        rows == 2 ? 330 + 310.0 * (i ~/ cols) : 270 + 210.0 * (i ~/ cols),
        trayScale: .8,
      );
    }
  }
}

class MemoryCard extends Pic with Touchable {
  MemoryCard(this.value, this.front, this.onTap, {super.x, super.y})
    : super(_back, 260, 320);

  final int value;
  final Painter front;
  final void Function(MemoryCard) onTap;
  bool open = false;
  double _turn = 0;

  static void _back(Canvas c) {
    shape(c, box(-124, -154, 248, 308, 28), red, line: 9);
    snowflake(c);
  }

  void _face(Canvas c) {
    shape(c, box(-124, -154, 248, 308, 28), const Color(0xFFFFF6E3), line: 9);
    scaled(front, .68)(c);
  }

  @override
  void down(Vector2 p) => onTap(this);

  @override
  void update(double dt) {
    super.update(dt);
    _turn = (_turn + (open ? dt : -dt) * 4).clamp(0, 1);
  }

  @override
  void render(Canvas canvas) {
    painter = _turn > .5 ? _face : _back;
    canvas.save();
    canvas.translate(size.x / 2, 0);
    canvas.scale((1 - 2 * _turn).abs(), 1);
    canvas.translate(-size.x / 2, 0);
    super.render(canvas);
    canvas.restore();
  }
}

class Pairs extends Level {
  final cards = <MemoryCard>[];
  final _open = <MemoryCard>[];

  @override
  void build() {
    final fronts = <Painter>[santa, reindeer, snowman()];
    final values = [0, 0, 1, 1, 2, 2]..shuffle();
    for (var i = 0; i < 6; i++) {
      cards.add(
        MemoryCard(
          values[i],
          fronts[values[i]],
          _tap,
          x: 460 + 340.0 * (i % 3),
          y: i < 3 ? 260 : 640,
        ),
      );
    }
    addAll(cards);
  }

  void _tap(MemoryCard card) {
    if (card.open || _open.length == 2) return;
    card.open = true;
    _open.add(card);
    Sound.play('pop');
    if (_open.length < 2) return;
    if (_open[0].value == _open[1].value) {
      for (final c in _open) {
        c.hop();
      }
      _open.clear();
      Sound.play('chime');
      if (cards.every((c) => c.open)) finish();
      return;
    }
    add(
      TimerComponent(
        period: 1.4,
        removeOnFinish: true,
        onTick: () {
          for (final c in _open) {
            c.open = false;
          }
          _open.clear();
        },
      ),
    );
  }

  @override
  Hint? nextHint() {
    if (_open.length == 2) return null;
    final wanted = _open.firstOrNull?.value;
    final card = cards
        .where((c) => !c.open && (wanted == null || c.value == wanted))
        .firstOrNull;
    return card == null ? null : (card.position, null);
  }
}

/// From the front of the sleigh to the reindeer's collar; 260 x 120.
void reins(Canvas c) {
  for (final y in [-38.0, -20.0]) {
    final rein = Path()
      ..moveTo(-115, y)
      ..quadraticBezierTo(0, 20, 115, 35);
    c.drawPath(rein, stroke(ink, 14));
    c.drawPath(rein, stroke(brown, 7));
  }
}

/// A row of six presents that repeats a pattern, and the tray for its two
/// missing ends: both answers and one colour that is not in the row.
({List<Color> row, List<Color> tray}) sleighPuzzle(Random random) {
  final colors = [red, blue, yellow, green]..shuffle(random);
  // The two holes never share a colour: each tray present is single.
  const patterns = [
    [0, 1, 0, 1, 0, 1],
    [0, 1, 2, 0, 1, 2],
    [0, 0, 1, 0, 0, 1],
  ];
  final row = [
    for (final i in patterns[random.nextInt(patterns.length)]) colors[i],
  ];
  final decoy = colors.firstWhere((c) => !row.contains(c));
  return (row: row, tray: [row[4], row[5], decoy]..shuffle(random));
}

class SleighPattern extends Level {
  SleighPattern([Random? random]) : _random = random ?? Random();

  final Random _random;
  final _row = <Pic>[];
  final _team = <Pic>[];

  @override
  double get finishTime => 5;

  @override
  void build() {
    final (row: pattern, :tray) = sleighPuzzle(_random);
    for (var i = 0; i < 6; i++) {
      final x = 320.0 + 200 * i;
      if (i < 4) {
        final p = Pic(present(pattern[i]), 150, 160, x: x, y: 180);
        _row.add(p);
        add(p);
      } else {
        add(Pic(hole(84), 168, 168, x: x, y: 180));
        spots.add(Spot(pattern[i], x, 180));
      }
    }
    _team.addAll([
      Pic(santa, 300, 400, x: 600, y: 415, k: .75),
      Pic(sleigh, 560, 300, x: 620, y: 520, priority: 3),
      Pic(reins, 260, 120, x: 905, y: 500),
      Pic(reindeer, 300, 380, x: 1060, y: 490, k: .75),
    ]);
    addAll(_team);
    for (var i = 0; i < 3; i++) {
      addItem(present(tray[i]), 170, 170, tray[i], 500 + 300.0 * i, 780);
    }
  }

  @override
  void celebrate() {
    final fly = Vector2(1500, -500);
    final placedItems = items.where((i) => i.spot != null);
    // Tray leftovers fly as plain pictures, which no finger can drop back.
    final leftovers = [
      for (final i in items.where((i) => i.spot == null))
        Pic(i.painter, i.size.x / i.k, i.size.y / i.k, x: i.x, y: i.y, k: i.k)
          ..scale = i.scale.clone(),
    ];
    items.where((i) => i.spot == null).forEach(remove);
    addAll(leftovers);
    for (final p in [..._row, ...placedItems, ...leftovers]) {
      p.priority = 2;
      p.add(
        ScaleEffect.to(
          Vector2.all(.6),
          EffectController(duration: .8, startDelay: .3),
        ),
      );
      p.add(
        SequenceEffect([
          MoveEffect.to(
            Vector2(480 + p.position.x / 1600 * 220, 470),
            EffectController(duration: .8, startDelay: .3),
          ),
          MoveEffect.by(
            fly,
            EffectController(duration: 3, startDelay: .3, curve: Curves.easeIn),
          ),
        ]),
      );
    }
    for (final t in _team) {
      t.add(
        MoveEffect.by(
          fly,
          EffectController(duration: 3, startDelay: 1.4, curve: Curves.easeIn),
        ),
      );
    }
  }
}
