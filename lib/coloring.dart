import 'dart:math';
import 'dart:typed_data';

import 'package:flame/extensions.dart';
import 'package:flutter/painting.dart' show PathOperation;

import 'art.dart';
import 'levels.dart';
import 'pieces.dart';
import 'props.dart';
import 'sound.dart';

/// One colourable part of a picture; [details] are drawn over it.
typedef Area = ({List<Path> paths, Painter? details});

const _w = 1000.0, _h = 800.0;

Area _area(List<Path> paths, [Painter? details]) =>
    (paths: paths, details: details);

/// Moves and enlarges areas drawn in the coordinates of the game's art.
List<Area> _placed(double k, double dx, double dy, List<Area> areas) {
  final m = (Matrix4.translationValues(
    dx,
    dy,
    0,
  )..scaleByDouble(k, k, 1, 1)).storage;
  return [
    for (final (:paths, :details) in areas)
      (
        paths: [for (final p in paths) p.transform(Float64List.fromList(m))],
        details: details == null ? null : scaled(details, k, dx, dy),
      ),
  ];
}

Area get _sky =>
    _area([Path()..addRect(const Rect.fromLTWH(-_w / 2, -_h / 2, _w, _h))]);

Area _snow(double top) => _area([
  Path()
    ..moveTo(-_w / 2, top)
    ..quadraticBezierTo(-_w / 4, top - 60, 0, top)
    ..quadraticBezierTo(_w / 4, top + 60, _w / 2, top - 20)
    ..lineTo(_w / 2, _h / 2)
    ..lineTo(-_w / 2, _h / 2)
    ..close(),
]);

List<Area> _present(double k, double dx, double dy) => _placed(k, dx, dy, [
  _area([box(-69, -20, 138, 94, 10), box(-76, -44, 152, 36, 10)]),
  _area([
    box(-24, -44, 48, 118, 2),
    oval(-30, -62, 60, 38),
    oval(30, -62, 60, 38),
  ]),
]);

Area _starArea(double r, double x, double y) => _area([
  poly([
    for (var i = 0; i < 10; i++)
      Offset(x, y) +
          Offset.fromDirection(-pi / 2 + i * pi / 5, i.isEven ? r : r * .52),
  ]),
]);

/// Hint positions are checked against the paths in coloring_test.dart.
typedef ColoringBoard = ({List<Area> areas, List<(Offset, double)> middles});

final coloringPictures = <ColoringBoard>[
  // Santa
  (
    areas: [
      _sky,
      _snow(230),
      ..._placed(1.8, 0, 5, [
        _area([box(-88, 150, 84, 66, 18), box(4, 150, 84, 66, 18)]),
        _area(
          [
            oval(-108, 72, 56, 90),
            oval(108, 72, 56, 90),
            box(-100, 0, 200, 176, 74),
          ],
          (c) {
            shape(c, box(-101, 104, 202, 26, 6), ink);
            shape(c, box(-22, 98, 44, 38, 8), white, line: 6);
            for (final s in [-1.0, 1.0]) {
              shape(c, circle(s * 114, 116, 23), white);
            }
          },
        ),
        // Too little of the face is visible to be an area of its own.
        _area([circle(0, -50, 74), santaBeard()], (c) {
          shape(
            c,
            Path.combine(
              PathOperation.difference,
              circle(0, -50, 74),
              santaBeard(),
            ),
            skin,
          );
          face(c, 0, -54, gap: 21, smile: false);
          shape(c, circle(0, -32, 14), const Color(0xFFFFAF95), line: 5);
          c.drawArc(
            const Rect.fromLTWH(-20, -14, 40, 28),
            .1,
            pi - .2,
            false,
            stroke(red, 8),
          );
        }),
        _area([pointedHat()], (c) {
          shape(c, circle(100, -118, 21), white);
          shape(c, box(-86, -108, 172, 36, 18), white);
        }),
      ]),
      ..._present(1.6, -372, 250),
    ],
    middles: const [
      (Offset(-315, -215), 185.0),
      (Offset(415, 315), 85.0),
      (Offset(-125, 335), 35.0),
      (Offset(-75, 195), 105.0),
      (Offset(-5, -25), 125.0),
      (Offset(5, -235), 85.0),
      (Offset(-455, 215), 35.0),
      (Offset(-375, 215), 35.0),
    ],
  ),
  // Reindeer
  (
    areas: [
      _sky,
      _snow(230),
      ..._placed(1.95, 0, 10, [
        _area([
          for (final s in [-1.0, 1.0]) _antler(s),
        ]),
        _area([
          box(-69, 130, 42, 56, 12),
          box(27, 130, 42, 56, 12),
          oval(0, 105, 176, 146),
        ]),
        _area([oval(0, 122, 104, 96)]),
        _area([
          oval(-96, -58, 72, 42),
          oval(96, -58, 72, 42),
          oval(0, -26, 154, 164),
        ]),
        _area([oval(0, 22, 134, 106)], (c) {
          face(c, 0, -48, gap: 32, smile: false);
          c.drawArc(
            const Rect.fromLTWH(-22, 20, 44, 26),
            .2,
            pi - .4,
            false,
            stroke(ink, 6),
          );
        }),
        _area([circle(0, -4, 32)]),
      ]),
      _starArea(85, -370, -250),
    ],
    middles: const [
      (Offset(325, 75), 175.0),
      (Offset(-345, 295), 95.0),
      (Offset(-135, -255), 45.0),
      (Offset(-115, 155), 35.0),
      (Offset(-15, 245), 85.0),
      (Offset(-25, -125), 75.0),
      (Offset(-55, 95), 45.0),
      (Offset(-5, 5), 55.0),
      (Offset(-375, -265), 35.0),
    ],
  ),
  // Snowman
  (
    areas: [
      _sky,
      _snow(210),
      ..._placed(1.95, 0, 20, [
        _area([circle(0, 95, 92)], (c) {
          for (final y in [90.0, 130.0]) {
            dot(c, 0, y, 9, ink);
          }
        }),
        _area([circle(0, -45, 72)], (c) {
          face(c, 0, -58);
          shape(
            c,
            poly(const [Offset(-4, -48), Offset(-4, -26), Offset(38, -34)]),
            const Color(0xFFFF9F45),
            line: 5,
          );
        }),
        _area([box(24, 18, 44, 82, 12), box(-74, 2, 148, 42, 18)]),
        _area([box(-46, -190, 92, 82, 8), box(-72, -120, 144, 24, 10)]),
      ]),
      ..._placed(.75, -360, 90, [
        _area([box(-62, 250, 124, 150, 14)]),
        _area([for (final [t, b, h] in treeTiers) treeTier(t, b, h)]),
      ]),
    ],
    middles: const [
      (Offset(295, -215), 185.0),
      (Offset(415, 295), 85.0),
      (Offset(-65, 225), 115.0),
      (Offset(-45, -75), 95.0),
      (Offset(-95, 65), 45.0),
      (Offset(-5, -265), 85.0),
      (Offset(-375, 355), 35.0),
      (Offset(-365, 155), 105.0),
    ],
  ),
  // Christmas tree
  (
    areas: [
      _sky,
      _snow(260),
      ..._placed(.98, 0, 10, [
        _area([box(-60, 260, 120, 130, 14)]),
        for (final [t, b, h] in treeTiers) _area([treeTier(t, b, h)]),
        _area([circle(-115, 205, 62), circle(115, 205, 62)]),
        _area([circle(0, 20, 62)]),
      ]),
      _starArea(75, 0, -315),
      ..._present(1.6, 370, 250),
    ],
    middles: const [
      (Offset(-305, -155), 195.0),
      (Offset(-345, 315), 85.0),
      (Offset(-25, 345), 35.0),
      (Offset(-5, 165), 55.0),
      (Offset(-105, 45), 45.0),
      (Offset(-5, -165), 75.0),
      (Offset(-115, 195), 45.0),
      (Offset(-5, 15), 45.0),
      (Offset(-5, -325), 35.0),
      (Offset(285, 215), 35.0),
      (Offset(365, 215), 35.0),
    ],
  ),
  // Elf
  (
    areas: [
      _sky,
      _snow(230),
      ..._placed(1.95, 0, 10, [
        _area([
          box(-49, 126, 34, 44, 8),
          box(15, 126, 34, 44, 8),
          oval(-42, 170, 72, 40),
          oval(42, 170, 72, 40),
        ]),
        _area(
          [
            oval(-76, 66, 44, 82),
            oval(76, 66, 44, 82),
            poly(const [
              Offset(-46, 8),
              Offset(46, 8),
              Offset(80, 136),
              Offset(-80, 136),
            ]),
          ],
          (c) {
            shape(c, box(-68, 88, 136, 20, 6), ink);
            shape(c, circle(-82, 106, 18), white);
            shape(c, circle(82, 106, 18), white);
          },
        ),
        _area([
          for (final s in [-1.0, 1.0])
            poly([
              Offset(s * 54, -76),
              Offset(s * 122, -90),
              Offset(s * 58, -22),
            ]),
          circle(0, -48, 70),
        ], (c) => face(c, 0, -42)),
        _area([
          poly(const [
            Offset(-64, 8),
            Offset(-36, 72),
            Offset(0, 22),
            Offset(36, 72),
            Offset(64, 8),
          ]),
        ]),
        _area([pointedHat()]),
        _area([box(-82, -112, 164, 40, 18), circle(100, -118, 22)]),
      ]),
      ..._present(1.6, 370, 250),
    ],
    middles: const [
      (Offset(-325, -225), 175.0),
      (Offset(-345, 295), 95.0),
      (Offset(-75, 335), 45.0),
      (Offset(-5, 185), 75.0),
      (Offset(-55, -55), 75.0),
      (Offset(-65, 65), 35.0),
      (Offset(15, -285), 75.0),
      (Offset(185, -225), 35.0),
      (Offset(285, 215), 35.0),
      (Offset(365, 215), 35.0),
    ],
  ),
  // Sleigh
  (
    areas: [
      _sky,
      _snow(200),
      _starArea(85, -360, -270),
      _area([circle(330, -230, 95)]),
      ..._present(1.7, 190, 0),
      ..._placed(1.5, -90, 0, [
        _area([sackBody()]),
        _area([box(-108, -134, 216, 48, 22)]),
      ]),
      ..._placed(1.45, 0, 150, [
        _area([
          box(-122, 60, 26, 60, 4),
          box(98, 60, 26, 60, 4),
          box(-220, 104, 450, 38, 19),
        ]),
        _area([sleighBody()]),
        _area([
          Path()
            ..moveTo(-196, -10)
            ..quadraticBezierTo(0, 44, 196, -14)
            ..lineTo(176, 44)
            ..quadraticBezierTo(0, 98, -176, 40)
            ..close(),
        ]),
      ]),
    ],
    middles: const [
      (Offset(115, -285), 115.0),
      (Offset(-405, 275), 95.0),
      (Offset(-365, -285), 35.0),
      (Offset(325, -235), 85.0),
      (Offset(115, -35), 35.0),
      (Offset(135, -105), 35.0),
      (Offset(-155, -15), 115.0),
      (Offset(-215, -165), 35.0),
      (Offset(-165, 325), 35.0),
      (Offset(-295, 35), 35.0),
      (Offset(-215, 185), 35.0),
    ],
  ),
];

Path _antler(double s) => poly([
  for (final (x, y) in const [
    (26.0, -84.0),
    (54.0, -84.0),
    (68.0, -112.0),
    (120.0, -118.0),
    (124.0, -142.0),
    (90.0, -142.0),
    (108.0, -172.0),
    (86.0, -186.0),
    (62.0, -150.0),
    (48.0, -184.0),
    (24.0, -174.0),
    (40.0, -124.0),
  ])
    Offset(s * x, y),
]);

/// The colours of one picture and the finger that changes them.
class ColoringPicture extends Pic with Touchable {
  ColoringPicture(this.board, this.onTap, {super.x, super.y})
    : colors = List.filled(board.areas.length, white),
      super((_) {}, _w, _h) {
    painter = _paint;
  }

  final ColoringBoard board;
  List<Area> get areas => board.areas;
  final List<Color> colors;
  final void Function(int area) onTap;

  void _paint(Canvas c) {
    c.save();
    c.clipRect(const Rect.fromLTWH(-_w / 2, -_h / 2, _w, _h));
    for (var i = 0; i < areas.length; i++) {
      for (final p in areas[i].paths) {
        shape(c, p, colors[i]);
      }
      areas[i].details?.call(c);
    }
    c.restore();
    c.drawPath(
      box(-_w / 2 - 6, -_h / 2 - 6, _w + 12, _h + 12, 16),
      stroke(ink, 12),
    );
  }

  /// The topmost area under [p], given in picture coordinates.
  int areaAt(Offset p) =>
      areas.lastIndexWhere((a) => a.paths.any((path) => path.contains(p)));

  /// Like [areaAt], but a near miss into the sky or snow counts as a hit.
  int areaNear(Offset p) {
    final exact = areaAt(p);
    if (exact > 1) return exact;
    return [
      exact,
      for (var i = 0; i < 8; i++)
        areaAt(p + Offset.fromDirection(i * pi / 4, 35)),
    ].reduce(max);
  }

  List<(Offset, double)> get middles => board.middles;

  @override
  void down(Vector2 p) {
    final area = areaNear((p - position).toOffset());
    if (area >= 0) onTap(area);
  }
}

class Coloring extends Level {
  Coloring(this.board);

  final ColoringBoard board;
  late final canvas = ColoringPicture(board, _color, x: 680, y: 450);
  final _coloured = <int>{};
  Color? _chosen;
  late final TapPic _firstPaint;
  TapPic? _tick;

  static const _paints = [
    red,
    orange,
    yellow,
    green,
    blue,
    purple,
    brown,
    white,
  ];

  @override
  Painter get picture => ColoringPicture(board, (_) {}).painter;
  @override
  Size get pictureSize => const Size(_w + 24, _h + 24);

  @override
  void build() {
    add(canvas);
    for (var i = 0; i < _paints.length; i++) {
      final color = _paints[i];
      final paint = TapPic(
        (c) {
          final chosen = color == _chosen;
          if (chosen) shape(c, circle(0, 0, 74), white, line: 9);
          shape(c, circle(0, 0, chosen ? 58 : 52), color);
        },
        150,
        150,
        x: i.isEven ? 1310 : 1475,
        y: 115 + 160.0 * (i ~/ 2),
        onTap: () {
          _chosen = color;
          Sound.play('pop');
        },
      );
      if (i == 0) _firstPaint = paint;
      add(paint);
    }
  }

  void _color(int area) {
    if (done) return;
    // Tapping the picture first must work too.
    canvas.colors[area] = _chosen ??= _paints.first;
    _coloured.add(area);
    Sound.play('pop');
    if (_tick == null) add(_tick = tickButton(finish, 1392, 775));
  }

  @override
  Hint? nextHint() {
    if (_chosen == null) return (_firstPaint.position, null);
    for (var i = 0; i < board.areas.length; i++) {
      if (_coloured.contains(i)) continue;
      return (canvas.position + canvas.middles[i].$1.toVector2(), null);
    }
    return (_tick!.position, null);
  }
}
