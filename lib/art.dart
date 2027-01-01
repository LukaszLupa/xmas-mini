import 'dart:math';
import 'dart:ui' show PictureRecorder;

import 'package:flame/components.dart' show Component;
import 'package:flutter/painting.dart';

/// Draws a picture centred on (0, 0).
typedef Painter = void Function(Canvas c);

const ink = Color(0xFF4A3B5C);
const red = Color(0xFFE8505B);
const green = Color(0xFF4FB477);
const blue = Color(0xFF4D96E0);
const yellow = Color(0xFFFFCB47);
const white = Color(0xFFFFFFFF);
const skin = Color(0xFFFFD9BF);
const brown = Color(0xFFB9825A);

void shape(Canvas c, Path p, Color fill, {double line = 7}) {
  c.drawPath(p, Paint()..color = fill);
  c.drawPath(p, stroke(ink, line));
}

Paint stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Path circle(double x, double y, double r) =>
    Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

Path oval(double x, double y, double w, double h) =>
    Path()..addOval(Rect.fromCenter(center: Offset(x, y), width: w, height: h));

Path box(double left, double top, double w, double h, double r) => Path()
  ..addRRect(
    RRect.fromRectAndRadius(Rect.fromLTWH(left, top, w, h), Radius.circular(r)),
  );

Path poly(List<Offset> points) => Path()..addPolygon(points, true);

void text(Canvas c, String s, double x, double y, double size, Color color) {
  final t = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontSize: size,
        color: color,
        fontWeight: FontWeight.w900,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  t.paint(c, Offset(x - t.width / 2, y - t.height / 2));
  t.dispose();
}

/// Eyes, cheeks and (optionally) a smile around (x, y).
void face(
  Canvas c,
  double x,
  double y, {
  double gap = 26,
  bool asleep = false,
  bool smile = true,
}) {
  for (final side in [-1, 1]) {
    final ex = x + side * gap;
    if (asleep) {
      c.drawArc(
        Rect.fromCenter(center: Offset(ex, y - 4), width: 24, height: 18),
        0,
        pi,
        false,
        stroke(ink, 6),
      );
    } else {
      c.drawPath(oval(ex, y, 17, 23), Paint()..color = ink);
      c.drawPath(circle(ex + 3, y - 5, 4), Paint()..color = white);
    }
    c.drawPath(
      oval(x + side * (gap + 14), y + 22, 24, 16),
      Paint()..color = const Color(0x88FF8FA3),
    );
  }
  if (smile) {
    c.drawArc(
      Rect.fromCenter(center: Offset(x, y + 20), width: 38, height: 28),
      .2,
      pi - .4,
      false,
      stroke(ink, 6),
    );
  }
}

/// The same picture filled with a single colour.
Painter silhouette(Painter p, [Color color = const Color(0xFF7C86AD)]) => (c) {
  c.saveLayer(
    null,
    Paint()..colorFilter = ColorFilter.mode(color, BlendMode.srcIn),
  );
  p(c);
  c.restore();
};

Painter faded(Painter p, double opacity) => opacity == 1
    ? p
    : (c) {
        c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
        p(c);
        c.restore();
      };

Painter scaled(Painter p, double k, [double dx = 0, double dy = 0]) => (c) {
  c.save();
  c.translate(dx, dy);
  c.scale(k);
  p(c);
  c.restore();
};

/// Owns the drawings of a single scene. Shared assets use cached() instead.
mixin SceneArt on Component {
  final _release = <void Function()>[];

  Painter bitmap(Painter draw, double w, double h, [double k = 2]) =>
      _bitmap(draw, w, h, k, _release);

  /// Keep vectors sharp during scale animations without rebuilding paths.
  Painter recorded(Painter draw) {
    final recorder = PictureRecorder();
    draw(Canvas(recorder));
    final picture = recorder.endRecording();
    _release.add(picture.dispose);
    return (c) => c.drawPicture(picture);
  }

  @override
  void onRemove() {
    for (final dispose in _release) {
      dispose();
    }
    _release.clear();
    super.onRemove();
  }
}

/// The same picture drawn once into an image [k] times its size, for pictures
/// too complex to draw from scratch in every frame.
Painter cached(Painter p, double w, double h, [double k = 2]) =>
    _bitmap(p, w, h, k, null);

Painter _bitmap(
  Painter p,
  double w,
  double h,
  double k,
  List<void Function()>? release,
) {
  final recorder = PictureRecorder();
  p(
    Canvas(recorder)
      ..scale(k)
      ..translate(w / 2, h / 2),
  );
  final picture = recorder.endRecording();
  final image = picture.toImageSync((w * k).ceil(), (h * k).ceil());
  picture.dispose();
  release?.add(image.dispose);
  final from = Rect.fromLTWH(0, 0, w * k, h * k);
  final to = Rect.fromCenter(center: Offset.zero, width: w, height: h);
  final paint = Paint()..filterQuality = FilterQuality.medium;
  return (c) => c.drawImageRect(image, from, to, paint);
}

// ---- Characters ----

/// 300 x 380
Painter snowman({bool asleep = false, bool santaHat = false}) => (c) {
  for (final s in [-1.0, 1.0]) {
    c.drawPath(
      Path()
        ..moveTo(s * 80, 60)
        ..lineTo(s * 138, asleep ? 90 : 10)
        ..moveTo(s * 118, asleep ? 80 : 30)
        ..lineTo(s * 142, asleep ? 65 : 40),
      stroke(const Color(0xFF8A5A3C), 10),
    );
  }
  shape(c, circle(0, 95, 92), white);
  shape(c, circle(0, -45, 72), white);
  for (final y in [75.0, 115.0]) {
    c.drawPath(circle(0, y, 9), Paint()..color = ink);
  }
  face(c, 0, -58, asleep: asleep);
  shape(
    c,
    poly(const [Offset(-4, -48), Offset(-4, -26), Offset(38, -34)]),
    const Color(0xFFFF9F45),
    line: 5,
  );
  shape(c, box(28, 18, 30, 66, 10), red);
  shape(c, box(-66, 8, 132, 28, 14), red);
  if (santaHat) {
    scaled(redHat, .85, 0, -22)(c);
  } else {
    snowmanHat(c, 0, -110);
  }
};

void snowmanHat(Canvas c, double x, double y) {
  shape(c, box(x - 40, y - 72, 80, 74, 8), const Color(0xFF6C5B9E));
  c.drawRect(Rect.fromLTWH(x - 36, y - 24, 72, 16), Paint()..color = red);
  shape(c, box(x - 64, y - 8, 128, 18, 9), const Color(0xFF6C5B9E));
}

Path pointedHat() => Path()
  ..moveTo(-72, -88)
  ..quadraticBezierTo(-50, -190, 20, -188)
  ..quadraticBezierTo(80, -186, 96, -128)
  ..quadraticBezierTo(60, -150, 44, -138)
  ..quadraticBezierTo(66, -116, 72, -88)
  ..close();

void redHat(Canvas c) {
  shape(c, pointedHat(), red);
  shape(c, circle(100, -118, 21), white);
  shape(c, box(-86, -108, 172, 36, 18), white);
}

Path santaBeard() {
  var beard = circle(0, 8, 50);
  for (final o in const [
    [-46.0, -8.0, 36.0],
    [46.0, -8.0, 36.0],
    [-66.0, -44.0, 22.0],
    [66.0, -44.0, 22.0],
  ]) {
    beard = Path.combine(PathOperation.union, beard, circle(o[0], o[1], o[2]));
  }
  return beard;
}

/// 300 x 400
void santa(Canvas c) {
  shape(c, box(-74, 160, 66, 38, 16), ink);
  shape(c, box(8, 160, 66, 38, 16), ink);
  for (final s in [-1.0, 1.0]) {
    shape(c, oval(s * 108, 72, 52, 86), red);
    shape(c, circle(s * 114, 116, 23), white);
  }
  shape(c, box(-100, 0, 200, 176, 74), red);
  shape(c, box(-103, 92, 206, 30, 6), ink);
  shape(c, box(-24, 86, 48, 42, 8), yellow, line: 6);
  shape(c, circle(0, -50, 74), skin);
  shape(c, santaBeard(), white);
  face(c, 0, -54, gap: 21, smile: false);
  c.drawArc(
    const Rect.fromLTWH(-20, -14, 40, 28),
    .1,
    pi - .2,
    false,
    stroke(red, 8),
  );
  shape(c, circle(0, -32, 14), const Color(0xFFFFAF95), line: 5);
  redHat(c);
}

/// 300 x 380
void reindeer(Canvas c) {
  for (final s in [-1.0, 1.0]) {
    final antler = Path()
      ..moveTo(s * 36, -80)
      ..quadraticBezierTo(s * 46, -130, s * 92, -168)
      ..moveTo(s * 56, -130)
      ..lineTo(s * 38, -172)
      ..moveTo(s * 66, -144)
      ..lineTo(s * 122, -132);
    c.drawPath(antler, stroke(ink, 26));
    c.drawPath(antler, stroke(const Color(0xFFE3BE8B), 13));
    shape(c, box(s * 48 - 21, 130, 42, 56, 12), brown);
    c.save();
    c.translate(s * 92, -62);
    c.rotate(s * -.35);
    shape(c, oval(0, 0, 66, 36), brown);
    c.restore();
  }
  shape(c, oval(0, 105, 176, 146), brown);
  c.drawPath(oval(0, 118, 100, 96), Paint()..color = const Color(0xFFF0D3AC));
  shape(c, oval(0, -26, 154, 164), brown);
  shape(c, oval(0, 14, 112, 82), const Color(0xFFF0D3AC));
  face(c, 0, -48, gap: 32, smile: false);
  c.drawArc(
    const Rect.fromLTWH(-22, 14, 44, 28),
    .2,
    pi - .4,
    false,
    stroke(ink, 6),
  );
  shape(c, circle(0, -2, 23), red);
  c.drawPath(circle(-7, -9, 6), Paint()..color = const Color(0xCCFFFFFF));
  shape(c, box(-58, 48, 116, 24, 12), green);
  shape(c, circle(0, 74, 14), yellow, line: 5);
}

/// 240 x 380
void elf(Canvas c) => elfIn(green, red)(c);

/// 240 x 380
Painter elfIn(Color clothes, Color trim) => (c) {
  for (final s in [-1.0, 1.0]) {
    shape(c, box(s * 32 - 17, 120, 34, 50, 8), trim);
    shape(c, oval(s * 42, 172, 66, 32), clothes);
    shape(c, oval(s * 76, 66, 40, 78), clothes);
    shape(c, circle(s * 82, 104, 18), skin);
    shape(
      c,
      poly([Offset(s * 58, -70), Offset(s * 116, -84), Offset(s * 62, -28)]),
      skin,
    );
  }
  shape(
    c,
    poly(const [
      Offset(-46, 8),
      Offset(46, 8),
      Offset(78, 134),
      Offset(-78, 134),
    ]),
    clothes,
  );
  shape(c, box(-68, 80, 136, 22, 6), ink);
  shape(c, box(-16, 74, 32, 34, 6), yellow, line: 5);
  shape(c, circle(0, -48, 70), skin);
  face(c, 0, -46);
  shape(
    c,
    poly(const [
      Offset(-60, 12),
      Offset(-30, 44),
      Offset(0, 18),
      Offset(30, 44),
      Offset(60, 12),
    ]),
    trim,
  );
  shape(c, pointedHat(), clothes);
  shape(c, circle(100, -118, 17), yellow);
  shape(c, box(-80, -106, 160, 32, 16), trim);
};

// ---- Objects ----

/// 600 x 760
void tree(Canvas c) {
  shape(c, box(-45, 260, 90, 110, 14), const Color(0xFF9C6B4A), line: 9);
  for (final [top, bottom, half] in treeTiers) {
    shape(c, treeTier(top, bottom, half), green, line: 9);
    c.drawPath(
      Path()
        ..moveTo(-half * .72, bottom - 22)
        ..quadraticBezierTo(0, bottom + 4, half * .72, bottom - 22),
      stroke(const Color(0x55FFFFFF), 14),
    );
  }
}

const treeTiers = [
  [-60.0, 290.0, 290.0],
  [-200.0, 90.0, 225.0],
  [-335.0, -100.0, 160.0],
];

Path treeTier(double top, double bottom, double half) => Path()
  ..moveTo(0, top)
  ..quadraticBezierTo(half * .45, bottom - 90, half, bottom - 20)
  ..quadraticBezierTo(half * .5, bottom + 30, 0, bottom + 10)
  ..quadraticBezierTo(-half * .5, bottom + 30, -half, bottom - 20)
  ..quadraticBezierTo(-half * .45, bottom - 90, 0, top)
  ..close();

Painter star(double r, [Color color = yellow]) => (c) {
  shape(
    c,
    poly([
      for (var i = 0; i < 10; i++)
        Offset.fromDirection(-pi / 2 + i * pi / 5, i.isEven ? r : r * .52),
    ]),
    color,
  );
};

/// 150 x 170
Painter bauble(Color color) => (c) {
  shape(c, box(-16, -76, 32, 26, 6), yellow);
  shape(c, circle(0, 10, 62), color);
  c.drawPath(oval(-24, -14, 26, 36), Paint()..color = const Color(0x99FFFFFF));
  c.drawArc(
    const Rect.fromLTWH(-56, -30, 112, 70),
    .25,
    pi - .5,
    false,
    stroke(const Color(0xAAFFFFFF), 9),
  );
};

/// A tree lamp, 140 x 140; [glow] goes from 0 (off) to 1 (lit).
Painter bulb(Color color, double glow) => (c) {
  if (glow > 0) {
    c.drawCircle(
      const Offset(0, 8),
      66,
      Paint()..color = color.withValues(alpha: .45 * glow),
    );
  }
  shape(c, box(-15, -48, 30, 24, 5), brown, line: 6);
  // Off is a darker shade of the same colour, so a tap still shows.
  shape(
    c,
    oval(0, 10, 66, 82),
    Color.lerp(Color.lerp(color, ink, .55), color, glow)!,
  );
  c.drawPath(
    oval(-13, -4, 16, 26),
    Paint()..color = white.withValues(alpha: .25 + .5 * glow),
  );
};

/// 150 x 160
Painter present(Color color) => (c) {
  final ribbon = color == yellow ? red : yellow;
  shape(c, box(-62, -20, 124, 94, 10), color);
  shape(c, box(-15, -20, 30, 94, 2), ribbon, line: 5);
  shape(c, box(-70, -44, 140, 36, 10), color);
  shape(c, box(-17, -44, 34, 36, 2), ribbon, line: 5);
  shape(c, oval(-24, -58, 46, 28), ribbon, line: 6);
  shape(c, oval(24, -58, 46, 28), ribbon, line: 6);
  shape(c, circle(0, -54, 11), ribbon, line: 5);
};

Path sackBody() => Path()
  ..moveTo(-92, -112)
  ..quadraticBezierTo(-160, 130, -100, 134)
  ..lineTo(100, 134)
  ..quadraticBezierTo(160, 130, 92, -112)
  ..close();

/// 280 x 280
Painter sack(Color color) => (c) {
  shape(c, sackBody(), color);
  shape(c, box(-108, -134, 216, 44, 22), white);
  star(38, white)(c);
};

/// 90 x 150
void carrot(Canvas c) {
  for (final x in [-20.0, 0.0, 20.0]) {
    shape(c, oval(x, -52, 20, 42), green, line: 5);
  }
  shape(
    c,
    Path()
      ..moveTo(-32, -28)
      ..quadraticBezierTo(0, -52, 32, -28)
      ..quadraticBezierTo(26, 36, 0, 72)
      ..quadraticBezierTo(-26, 36, -32, -28)
      ..close(),
    const Color(0xFFFF9340),
  );
  c.drawLine(const Offset(-20, -8), const Offset(-4, -8), stroke(ink, 4));
  c.drawLine(const Offset(4, 14), const Offset(18, 14), stroke(ink, 4));
}

Painter snowball(double r) => (c) {
  shape(c, circle(0, 0, r - 4), white);
  c.drawArc(
    Rect.fromCircle(center: Offset.zero, radius: r * .74),
    .2,
    1.2,
    false,
    stroke(const Color(0xFFCFE3F2), r * .14),
  );
};

/// An empty place waiting for an item.
Painter hole(double r) => (c) {
  c.drawPath(circle(0, 0, r - 6), Paint()..color = const Color(0x55FFFFFF));
  for (var i = 0; i < 16; i++) {
    c.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: r - 6),
      i * pi / 8,
      pi / 14,
      false,
      stroke(const Color(0xFF7C86AD), 8),
    );
  }
};

/// 420 x 220
void snowPile(Canvas c) {
  shape(
    c,
    Path()
      ..moveTo(-200, 100)
      ..quadraticBezierTo(-190, 0, -110, -10)
      ..quadraticBezierTo(-60, -110, 20, -90)
      ..quadraticBezierTo(90, -90, 120, -10)
      ..quadraticBezierTo(195, 0, 200, 100)
      ..close(),
    white,
  );
}

Path sleighRunner() => Path()
  ..moveTo(-210, 125)
  ..lineTo(190, 125)
  ..quadraticBezierTo(260, 120, 250, 60);

Path sleighBody() => Path()
  ..moveTo(-230, -110)
  ..quadraticBezierTo(-170, -110, -160, -30)
  ..lineTo(110, -30)
  ..quadraticBezierTo(150, -40, 170, -90)
  ..quadraticBezierTo(240, -60, 190, 30)
  ..quadraticBezierTo(170, 84, 110, 84)
  ..lineTo(-130, 84)
  ..quadraticBezierTo(-225, 70, -230, -110)
  ..close();

/// 560 x 300, faces right.
void sleigh(Canvas c) {
  for (final x in [-110.0, 110.0]) {
    c.drawLine(Offset(x, 60), Offset(x, 122), stroke(ink, 16));
  }
  c.drawPath(sleighRunner(), stroke(ink, 26));
  c.drawPath(sleighRunner(), stroke(yellow, 12));
  shape(c, sleighBody(), red);
  c.drawPath(
    Path()
      ..moveTo(-176, 20)
      ..quadraticBezierTo(0, 60, 166, 10),
    stroke(yellow, 12),
  );
}

void snowflake(Canvas c) {
  for (var i = 0; i < 6; i++) {
    c.save();
    c.rotate(i * pi / 3);
    c.drawPath(
      Path()
        ..lineTo(0, -62)
        ..moveTo(-18, -54)
        ..lineTo(0, -36)
        ..lineTo(18, -54),
      stroke(white, 11),
    );
    c.restore();
  }
}

/// Pointing hand; the fingertip is at (0, 0).
void hand(Canvas c) {
  c.save();
  c.rotate(-.35);
  shape(c, box(-14, 84, 100, 86, 34), white, line: 8);
  shape(c, box(-18, 0, 38, 124, 19), white, line: 8);
  c.drawRect(const Rect.fromLTWH(-10, 92, 26, 34), Paint()..color = white);
  for (final x in [32.0, 58.0]) {
    c.drawLine(Offset(x, 90), Offset(x, 116), stroke(ink, 7));
  }
  shape(c, box(-6, 160, 88, 36, 10), red, line: 8);
  c.restore();
}

/// 640 x 640 picture for the jigsaw.
void santaPicture(Canvas c) {
  c.save();
  c.clipRect(const Rect.fromLTWH(-320, -320, 640, 640));
  c.drawRect(
    const Rect.fromLTWH(-320, -320, 640, 640),
    Paint()..color = const Color(0xFF9FD0F0),
  );
  c.drawPath(oval(0, 300, 900, 300), Paint()..color = white);
  scaled(tree, .42, -225, 90)(c);
  scaled(present(blue), 1, 235, 215)(c);
  scaled(star(40), 1, 230, -220)(c);
  scaled(star(26), 1, -230, -230)(c);
  scaled(santa, 1.45)(c);
  c.restore();
}
