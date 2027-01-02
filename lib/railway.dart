import 'dart:collection';
import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import 'art.dart';
import 'levels.dart';
import 'maze.dart' show Cell;
import 'pieces.dart';
import 'props.dart';
import 'sound.dart';

enum Track { straight, curve, bridge }

enum Obstacle { mountain, drift, river }

/// A track lying in a cell, turned clockwise by [turns] quarters.
typedef Laid = (Track track, int turns);

/// Directions are 0 east, 1 south, 2 west, 3 north.
Cell beside(Cell c, int direction) => switch (direction) {
  0 => (c.$1 + 1, c.$2),
  1 => (c.$1, c.$2 + 1),
  2 => (c.$1 - 1, c.$2),
  _ => (c.$1, c.$2 - 1),
};

int opposite(int direction) => (direction + 2) % 4;

int turnsOf(Track track) => track == Track.curve ? 4 : 2;

List<int> endsOf(Laid laid) => switch (laid) {
  (Track.curve, final t) => [t, (t + 1) % 4],
  (_, final t) => [t, t + 2],
};

/// How far the train gets on the tracks laid so far.
typedef Line = ({
  List<(Cell, Laid)> cells,
  Cell end,
  int heading,
  bool arrived,
});

/// The rules of the level: a random land that can always be crossed.
class Railway {
  Railway(Random random) {
    do {
      start = (0, random.nextInt(rows));
      goal = (cols - 1, random.nextInt(rows));
      final river = 2 + random.nextInt(cols - 4);
      land
        ..clear()
        ..addAll({for (var y = 0; y < rows; y++) (river, y): Obstacle.river});
      final free = [
        for (var x = 0; x < cols; x++)
          for (var y = 0; y < rows; y++)
            if (x != river &&
                !{
                  start,
                  goal,
                  beside(start, 0),
                  beside(goal, 2),
                }.contains((x, y)))
              (x, y),
      ]..shuffle(random);
      for (final (i, c) in free.take(5).indexed) {
        land[c] = i.isEven ? Obstacle.mountain : Obstacle.drift;
      }
    } while (route(beside(start, 0), 0) == null);
  }

  static const cols = 6, rows = 4;

  /// The train leaves [start] and enters [goal] heading east.
  late Cell start;
  late Cell goal;
  final land = <Cell, Obstacle>{};
  final tracks = <Cell, Laid>{};

  bool _inside(Cell c) => c.$1 >= 0 && c.$2 >= 0 && c.$1 < cols && c.$2 < rows;

  bool fits(Track track, Cell c) =>
      _inside(c) &&
      c != start &&
      c != goal &&
      land[c] == (track == Track.bridge ? Obstacle.river : null);

  /// Whether the track on that [side] of the cell runs into it.
  bool leadsHere(Cell c, int side) {
    final laid = tracks[beside(c, side)];
    return laid != null && endsOf(laid).contains(opposite(side));
  }

  /// Bridges build themselves wherever a track on either bank leads to the river.
  void _buildBridges() {
    land.forEach((c, obstacle) {
      if (obstacle != Obstacle.river) return;
      if (leadsHere(c, 0) || leadsHere(c, 2)) {
        tracks[c] = (Track.bridge, 0);
      } else {
        tracks.remove(c);
      }
    });
  }

  /// Lays the track turned the way that joins its neighbours best.
  bool lay(Track track, Cell c) {
    if (track == Track.bridge || !fits(track, c)) return false;
    int score(int turns) => endsOf((track, turns)).fold(0, (sum, d) {
      final next = beside(c, d);
      final ends = next == start
          ? const [0]
          : next == goal
          ? const [2]
          : tracks[next] == null
          ? null
          : endsOf(tracks[next]!);
      if (ends != null) return sum + (ends.contains(opposite(d)) ? 2 : -1);
      final open =
          _inside(next) &&
          land[next] != Obstacle.mountain &&
          land[next] != Obstacle.drift;
      return sum + (open ? 0 : -1);
    });
    var best = 0;
    for (var t = 1; t < turnsOf(track); t++) {
      if (score(t) > score(best)) best = t;
    }
    tracks[c] = (track, best);
    _buildBridges();
    return true;
  }

  /// Empty cells where [track] would join the start, the goal or another track.
  /// [moving] is the cell it is being taken from, so it joins nothing there.
  List<Cell> spots(Track track, [Cell? moving]) {
    bool joins(Cell c, int side) {
      final next = beside(c, side);
      if (next == start) return side == 2;
      if (next == goal) return side == 0;
      if (next == moving) return false;
      // A bridge stays only if something beyond the moved track leads to it.
      if (tracks[next]?.$1 == Track.bridge && beside(next, side) == moving) {
        return false;
      }
      return leadsHere(c, side);
    }

    return [
      for (var x = 0; x < cols; x++)
        for (var y = 0; y < rows; y++)
          if (fits(track, (x, y)) &&
              !tracks.containsKey((x, y)) &&
              [0, 1, 2, 3].any((side) => joins((x, y), side)))
            (x, y),
    ];
  }

  /// Takes a laid track to another cell, turned to suit its new neighbours.
  bool move(Cell from, Cell to) {
    final laid = tracks[from];
    if (laid == null || from == to || !fits(laid.$1, to)) return false;
    if (laid.$1 == Track.bridge) return false;
    tracks.remove(from);
    _buildBridges();
    return lay(laid.$1, to);
  }

  bool turn(Cell c) {
    final laid = tracks[c];
    if (laid == null || laid.$1 == Track.bridge) return false;
    tracks[c] = (laid.$1, (laid.$2 + 1) % turnsOf(laid.$1));
    _buildBridges();
    return true;
  }

  bool remove(Cell c) {
    if (tracks[c] == null || tracks[c]!.$1 == Track.bridge) return false;
    tracks.remove(c);
    _buildBridges();
    return true;
  }

  /// Never loops: every track has two ends and [start] has none to return to.
  Line line() {
    final cells = <(Cell, Laid)>[];
    var at = beside(start, 0);
    var heading = 0;
    while (true) {
      final arrived = at == goal && heading == 0;
      final laid = tracks[at];
      final ends = laid == null ? const <int>[] : endsOf(laid);
      final from = opposite(heading);
      if (arrived || !ends.contains(from)) {
        return (cells: cells, end: at, heading: heading, arrived: arrived);
      }
      cells.add((at, laid!));
      heading = ends.firstWhere((d) => d != from);
      at = beside(at, heading);
    }
  }

  /// The shortest way to the goal for a train entering [from], or null.
  List<(Cell, Laid)>? route(
    Cell from,
    int heading, [
    Set<Cell> avoid = const {},
  ]) {
    final first = (from, heading);
    final cameFrom = <(Cell, int), ((Cell, int), Laid)?>{first: null};
    final queue = Queue.of([first]);
    while (queue.isNotEmpty) {
      final state = queue.removeFirst();
      final (at, h) = state;
      if (at == goal && h == 0) {
        final way = <(Cell, Laid)>[];
        for (var s = cameFrom[state]; s != null; s = cameFrom[s.$1]) {
          way.add((s.$1.$1, s.$2));
        }
        return way.reversed.toList();
      }
      if (avoid.contains(at)) continue;
      final back = opposite(h);
      for (final (laid, exit) in <(Laid, int)>[
        ((land[at] == null ? Track.straight : Track.bridge, h % 2), h),
        ((Track.curve, back), (back + 1) % 4),
        ((Track.curve, (back + 3) % 4), (back + 3) % 4),
      ]) {
        final next = (beside(at, exit), exit);
        if (!fits(laid.$1, at) || cameFrom.containsKey(next)) continue;
        cameFrom[next] = (state, laid);
        queue.add(next);
      }
    }
    return null;
  }

  /// The first missing or wrong track, keeping the child's own line if it can
  /// still lead to the goal.
  (Cell, Laid)? nextStep() {
    final l = line();
    if (l.arrived) return null;
    final way =
        route(l.end, l.heading, {for (final (c, _) in l.cells) c}) ??
        route(beside(start, 0), 0)!;
    return way.firstWhere((s) => tracks[s.$1] != s.$2);
  }
}

class TrainLevel extends Level {
  static const side = 180.0, left = 190.0, top = 90.0;

  final railway = Railway(Random());
  late final Train train;
  late final Pic _santa;
  late final TapPic startButton;
  final tray = <Track, Item>{};

  /// How much of each bridge stands, from 0 to 1.
  final built = <Cell, double>{};
  bool riding = false;

  static Vector2 center(Cell c) =>
      Vector2(left + side * (c.$1 + .5), top + side * (c.$2 + .5));

  static Cell cellAt(Vector2 p) =>
      (((p.x - left) / side).floor(), ((p.y - top) / side).floor());

  @override
  void build() {
    add(_Land(this));
    final end = center(railway.goal);
    add(_santa = Pic(_santaInSleigh, 170, 150, x: end.x + 22, y: end.y + 14));
    add(train = Train(center(railway.start)));
    for (final (i, track) in [Track.straight, Track.curve].indexed) {
      final item = tray[track] = _TrackItem(
        this,
        track,
        x: 1430,
        y: 150 + 180.0 * i,
      );
      add(item);
    }
    add(
      startButton = TapPic(
        (c) => faded(_play, riding ? .35 : 1)(c),
        150,
        150,
        x: 1430,
        y: 745,
        onTap: _go,
      ),
    );
  }

  static void _santaInSleigh(Canvas c) {
    scaled(santa, .29, -8, -22)(c);
    scaled(sleigh, .3, 0, 22)(c);
  }

  static void _play(Canvas c) {
    shape(c, circle(0, 0, 70), green, line: 9);
    shape(
      c,
      poly(const [Offset(-22, -36), Offset(40, 0), Offset(-22, 36)]),
      white,
    );
  }

  void drop(Track track, Vector2 at) {
    final ok = !riding && railway.lay(track, cellAt(at));
    Sound.play(ok ? 'chime' : 'boop');
    final item = tray[track]!;
    // A laid track stays on the board, so the tray simply has a new one.
    if (ok) item.position = item.home;
    item.settle(item.home, 1, 10);
  }

  void tapped(Vector2 at) {
    if (!riding && railway.turn(cellAt(at))) Sound.play('pop');
  }

  /// A laid track dragged off the board is gone; on it, it moves to a free
  /// place or stays where it was.
  void pulled(Cell cell, Vector2 to) {
    final target = cellAt(to);
    if (riding || target == cell) return;
    if (!_Land.covers(target)) {
      if (railway.remove(cell)) Sound.play('boop');
    } else if (railway.tracks[cell] case (final track, _)
        when track != Track.bridge) {
      final ok =
          !railway.tracks.containsKey(target) && railway.move(cell, target);
      Sound.play(ok ? 'chime' : 'boop');
    }
  }

  void _go() {
    if (riding) return;
    riding = true;
    Sound.play('whistle');
    final line = railway.line();
    train.go(line, onArrived: finish, onReturned: () => riding = false);
  }

  @override
  void celebrate() => _santa.hop();

  @override
  Hint? nextHint() {
    if (riding) return null;
    final step = railway.nextStep();
    if (step == null) return (startButton.position, null);
    final (cell, (track, _)) = step;
    return railway.tracks[cell]?.$1 == track
        ? (center(cell), null)
        : (tray[track]!.position, center(cell));
  }
}

class _TrackItem extends Item {
  _TrackItem(this.level, Track track, {super.x, super.y})
    : super(
        (c) {
          shape(c, box(-72, -72, 144, 144, 20), cream);
          c.save();
          c.clipPath(box(-68, -68, 136, 136, 16));
          // A curve lies in one corner of its cell; here it is centred.
          final shift = track == Track.curve ? -20.0 : 0.0;
          scaled(trackPicture((track, 0)), .76, shift, shift)(c);
          c.restore();
        },
        150,
        150,
        itemKey: track,
        onDrop: (item) => level.drop(track, item.position),
      );

  final TrainLevel level;
  bool held = false;

  @override
  bool get touchable => !level.riding;

  @override
  void down(Vector2 p) {
    held = true;
    super.down(p);
  }

  @override
  void up() {
    held = false;
    super.up();
  }
}

class _Land extends Pic with Touchable {
  _Land(this.level)
    : super(
        level.bitmap(_ground(level.railway), _w + 40, _h + 40),
        _w,
        _h,
        x: TrainLevel.left + _w / 2,
        y: TrainLevel.top + _h / 2,
      );

  static const _w = Railway.cols * TrainLevel.side;
  static const _h = Railway.rows * TrainLevel.side;

  final TrainLevel level;

  static bool covers(Cell c) =>
      c.$1 >= 0 && c.$2 >= 0 && c.$1 < Railway.cols && c.$2 < Railway.rows;

  /// Where the finger pressed and where it is now.
  Vector2? _from, _at;
  bool _dragged = false;

  @override
  bool get touchable => !level.riding;

  @override
  void down(Vector2 p) {
    _from = p.clone();
    _at = p.clone();
    _dragged = false;
  }

  @override
  void move(Vector2 p) {
    _at = p.clone();
    // A small wobble of a child's finger is still a tap.
    _dragged |= p.distanceTo(_from!) > 40;
  }

  @override
  void up() {
    final from = _from!;
    _from = null;
    if (_dragged) {
      level.pulled(TrainLevel.cellAt(from), _at!);
    } else {
      level.tapped(from);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    final tracks = level.railway.tracks;
    level.built.removeWhere((cell, _) => !tracks.containsKey(cell));
    tracks.forEach((cell, laid) {
      if (laid.$1 != Track.bridge) return;
      // Quicker than the train can get to the river.
      level.built[cell] = min(1, (level.built[cell] ?? 0) + dt / .6);
    });
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final held = _from != null && _dragged && !level.riding
        ? TrainLevel.cellAt(_from!)
        : null;
    if (!level.riding) _glow(canvas, held);
    level.railway.tracks.forEach((cell, laid) {
      // The pulled track follows the finger.
      final at = cell == held && laid.$1 != Track.bridge
          ? _at! - Vector2(TrainLevel.left, TrainLevel.top)
          : Vector2(cell.$1 + .5, cell.$2 + .5) * TrainLevel.side;
      final built = laid.$1 == Track.bridge ? level.built[cell] ?? 0 : 1;
      canvas.save();
      if (built < 1) {
        // The bridge grows from the bank its track comes from.
        const side = TrainLevel.side;
        final width = side * built;
        final x = level.railway.leadsHere(cell, 2) ? 0 : side - width;
        canvas.clipRect(
          Rect.fromLTWH(cell.$1 * side + x, cell.$2 * side, width, side),
        );
      }
      scaled(trackPicture(laid), 1, at.x, at.y)(canvas);
      canvas.restore();
    });
  }

  /// Green light on every place that the track in the finger can join.
  void _glow(Canvas canvas, Cell? pulled) {
    final railway = level.railway;
    final cells = {
      for (final item in level.tray.values.cast<_TrackItem>())
        if (item.held) ...railway.spots(item.itemKey as Track),
      if (railway.tracks[pulled] case (final track, _)
          when track != Track.bridge)
        ...railway.spots(track, pulled),
    };
    const side = TrainLevel.side;
    for (final (x, y) in cells) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(x * side, y * side, side, side).deflate(12),
        const Radius.circular(24),
      );
      canvas.drawRRect(r, Paint()..color = green.withValues(alpha: .3));
      canvas.drawRRect(
        r,
        stroke(green, 16)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
  }

  static Painter _ground(Railway railway) => (c) {
    const side = TrainLevel.side;
    c.translate(-_w / 2, -_h / 2);
    shape(c, box(-12, -12, _w + 24, _h + 24, 28), ink, line: 1);
    c.clipPath(box(-4, -4, _w + 8, _h + 8, 22));
    for (var x = 0; x < Railway.cols; x++) {
      for (var y = 0; y < Railway.rows; y++) {
        c.drawRect(
          Rect.fromLTWH(x * side - 4, y * side - 4, side + 8, side + 8),
          Paint()
            ..color = (x + y).isEven
                ? const Color(0xFFD3EBCB)
                : const Color(0xFFC4E2BD),
        );
      }
    }
    void at(Cell cell, Painter p) =>
        scaled(p, 1, side * (cell.$1 + .5), side * (cell.$2 + .5))(c);
    railway.land.forEach(
      (cell, o) => at(cell, switch (o) {
        Obstacle.river => river,
        Obstacle.mountain => mountain,
        Obstacle.drift => drift,
      }),
    );
    at(railway.start, trackPicture((Track.straight, 0)));
    at(railway.goal, trackPicture((Track.straight, 0)));
    at(railway.goal, station);
  };
}

const _water = Color(0xFF7CC0EE);

/// 180 x 180, flows from top to bottom.
void river(Canvas c) {
  c.drawRect(const Rect.fromLTWH(-62, -96, 124, 192), Paint()..color = cream);
  c.drawRect(const Rect.fromLTWH(-50, -96, 100, 192), Paint()..color = _water);
  for (final (x, y) in [(-22.0, -50.0), (20.0, 0.0), (-16.0, 52.0)]) {
    c.drawPath(
      Path()
        ..moveTo(x - 18, y)
        ..quadraticBezierTo(x - 9, y - 12, x, y)
        ..quadraticBezierTo(x + 9, y + 12, x + 18, y),
      stroke(white, 6),
    );
  }
}

/// 180 x 180
void drift(Canvas c) {
  c.drawPath(oval(0, 54, 172, 34), Paint()..color = const Color(0xFFA9CFE8));
  scaled(snowPile, .4, 0, 14)(c);
  scaled(blueSnowflake, .4, 2, 20)(c);
}

/// 180 x 180, a platform with a snowy roof.
void station(Canvas c) {
  shape(c, box(-46, 58, 130, 24, 6), grey);
  for (final x in [-30.0, 70.0]) {
    c.drawLine(Offset(x, -56), Offset(x, 58), stroke(ink, 14));
  }
  shape(
    c,
    poly(const [
      Offset(-58, -46),
      Offset(-30, -78),
      Offset(68, -78),
      Offset(88, -46),
    ]),
    red,
  );
  c.drawLine(const Offset(-26, -80), const Offset(64, -80), stroke(white, 12));
}

/// 180 x 180
void mountain(Canvas c) {
  void peak(double x, double top, double half) {
    shape(
      c,
      poly([Offset(x - half, 66), Offset(x, top), Offset(x + half, 66)]),
      grey,
    );
    final k = 44 / (66 - top);
    shape(
      c,
      poly([
        Offset(x - half * k, top + 44),
        Offset(x, top),
        Offset(x + half * k, top + 44),
        Offset(x, top + 30),
      ]),
      white,
      line: 6,
    );
  }

  peak(34, -30, 48);
  peak(-18, -68, 62);
}

/// 180 x 180, the rails run from edge to edge.
Painter trackPicture(Laid laid) => (c) {
  const half = TrainLevel.side / 2;
  final (track, turns) = laid;
  c.save();
  c.rotate(turns * pi / 2);
  if (track == Track.bridge) {
    shape(c, box(-76, -52, 152, 104, 8), cookie);
    for (final y in [-52.0, 52.0]) {
      c.drawLine(Offset(-78, y), Offset(78, y), stroke(ink, 20));
      c.drawLine(Offset(-78, y), Offset(78, y), stroke(red, 8));
    }
  }
  if (track == Track.curve) {
    // Around the south-east corner, from the east side to the south side.
    c.translate(half, half);
    for (var i = 0; i < 4; i++) {
      final a = pi + (i + .5) * pi / 8;
      final d = Offset(cos(a), sin(a));
      c.drawLine(d * (half - 36), d * (half + 36), stroke(wood, 14));
    }
    for (final r in [half - 20, half + 20]) {
      c.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r),
        pi,
        pi / 2,
        false,
        stroke(ink, 9),
      );
    }
  } else {
    for (var x = -67.5; x < half; x += 45) {
      c.drawLine(Offset(x, -36), Offset(x, 36), stroke(wood, 14));
    }
    for (final y in [-20.0, 20.0]) {
      c.drawLine(Offset(-half, y), Offset(half, y), stroke(ink, 9));
    }
  }
  c.restore();
};

/// An engine pulling a wagon with elves and a present.
class Train extends Component {
  Train(this.home) : super(priority: 20) {
    _follow(_wayFrom(home));
  }

  static const _gap = 105.0, _atHome = 110.0, _puffEvery = 70.0;

  final Vector2 home;
  late PathMetric _way;
  double _at = _atHome;
  double _to = _atHome;
  double _surprise = 0;
  bool _arrives = false;
  void Function()? _onArrived;
  void Function()? _onReturned;

  /// Where the engine is now.
  Offset get place => _way.getTangentForOffset(_at)!.position;

  /// Starts left of the cell so the wagon has somewhere to stand.
  static Path _wayFrom(Vector2 home) => Path()
    ..moveTo(home.x - 60, home.y)
    ..lineTo(home.x + TrainLevel.side / 2, home.y);

  void _follow(Path p) => _way = p.computeMetrics().first;

  void go(
    Line line, {
    required void Function() onArrived,
    required void Function() onReturned,
  }) {
    final path = _wayFrom(home);
    var heading = 0;
    for (final (cell, laid) in line.cells) {
      final c = TrainLevel.center(cell);
      final exit = endsOf(laid).firstWhere((d) => d != opposite(heading));
      final (dx, dy) = beside((0, 0), exit);
      const half = TrainLevel.side / 2;
      // This weight makes a quarter circle; on a straight it stays a line.
      path.conicTo(c.x, c.y, c.x + dx * half, c.y + dy * half, sqrt1_2);
      heading = exit;
    }
    _follow(path);
    _to = _way.length - 20;
    _arrives = line.arrived;
    _onArrived = onArrived;
    _onReturned = onReturned;
  }

  /// Puffs as it leaves and then along the way, faster when it goes faster.
  void _moveTo(double at) {
    int puffs(double at) => ((at - _atHome) / _puffEvery).ceil();
    if (puffs(at) != puffs(_at)) Sound.play('puff');
    _at = at;
  }

  @override
  void update(double dt) {
    if (_onArrived == null) return;
    if (_surprise > 0) {
      _surprise -= dt;
      if (_surprise <= 0) _to = _atHome;
      return;
    }
    if (_at < _to) {
      _moveTo(min(_to, _at + 280 * dt));
      if (_at < _to) return;
      if (_arrives) {
        _onArrived!();
        _onArrived = null;
      } else {
        _surprise = 1.6;
        Sound.play('boop');
      }
    } else {
      _moveTo(max(_to, _at - 600 * dt));
      if (_at > _to) return;
      _onArrived = null;
      _onReturned!();
    }
  }

  static final _wagon = wagon(red, [
    scaled(elf, .75),
    present(yellow),
    scaled(elfIn(blue, yellow), .75),
  ]);

  @override
  void render(Canvas canvas) {
    final cars = [
      (_way.getTangentForOffset(_at - _gap)!, _wagon, .37),
      (_way.getTangentForOffset(_at)!, train, .32),
    ]..sort((a, b) => a.$1.position.dy.compareTo(b.$1.position.dy));
    for (final (t, picture, k) in cars) {
      canvas.save();
      canvas.translate(t.position.dx, t.position.dy - 18);
      // Side views: they stay upright and only look the other way.
      canvas.scale(t.vector.dx < -.1 ? -k : k, k);
      picture(canvas);
      canvas.restore();
    }
    if (_surprise > 0) {
      final p = place;
      shape(canvas, circle(p.dx, p.dy - 105, 34), white);
      text(canvas, '?', p.dx, p.dy - 105, 48, red);
    }
  }
}
