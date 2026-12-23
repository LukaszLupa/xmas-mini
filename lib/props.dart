import 'dart:math';

import 'package:flutter/painting.dart';

import 'art.dart';

const orange = Color(0xFFFFA24C);
const purple = Color(0xFFA678D8);
const indigo = Color(0xFF5C6BC0);
const rainbow = [red, orange, yellow, green, blue, indigo, purple];
const wood = Color(0xFF9C6B4A);
const cream = Color(0xFFFFF6E3);
const cookie = Color(0xFFD9975B);
const grey = Color(0xFFA9B4CC);

void dot(Canvas c, double x, double y, double r, Color color) =>
    c.drawPath(circle(x, y, r), Paint()..color = color);

// ---- Small objects, each about 150 x 150 ----

void palette(Canvas c) {
  shape(c, oval(0, 0, 160, 128), const Color(0xFFE3BE8B));
  shape(c, circle(30, 34, 15), cream, line: 6);
  for (final (x, y, color) in [
    (-46.0, 8.0, red),
    (-26.0, -32.0, yellow),
    (20.0, -36.0, green),
    (52.0, -8.0, blue),
  ]) {
    dot(c, x, y, 17, color);
  }
}

void heart(Canvas c) => shape(
  c,
  Path()
    ..moveTo(0, 62)
    ..cubicTo(-110, -10, -60, -86, 0, -34)
    ..cubicTo(60, -86, 110, -10, 0, 62)
    ..close(),
  red,
);

void bell(Canvas c) {
  shape(c, circle(0, 52, 17), orange);
  shape(
    c,
    Path()
      ..moveTo(-66, 46)
      ..quadraticBezierTo(-42, 26, -42, -12)
      ..quadraticBezierTo(-38, -58, 0, -58)
      ..quadraticBezierTo(38, -58, 42, -12)
      ..quadraticBezierTo(42, 26, 66, 46)
      ..close(),
    yellow,
  );
  shape(c, oval(-24, -60, 44, 28), red, line: 6);
  shape(c, oval(24, -60, 44, 28), red, line: 6);
}

void candyCane(Canvas c) {
  final p = Path()
    ..moveTo(-26, 64)
    ..lineTo(-26, -26)
    ..arcToPoint(const Offset(34, -26), radius: const Radius.circular(30))
    ..lineTo(34, -10);
  c.drawPath(p, stroke(ink, 38));
  c.drawPath(p, stroke(white, 25));
  for (final m in p.computeMetrics()) {
    for (var d = 8.0; d < m.length; d += 36) {
      c.drawPath(
        m.extractPath(d, min(d + 9, m.length)),
        stroke(red, 25)..strokeCap = StrokeCap.butt,
      );
    }
  }
}

void gingerbread(Canvas c) {
  var body = circle(0, -36, 34);
  for (final p in [
    box(-26, -20, 52, 62, 20),
    box(-66, -8, 132, 30, 15),
    box(-38, 20, 34, 54, 16),
    box(4, 20, 34, 54, 16),
  ]) {
    body = Path.combine(PathOperation.union, body, p);
  }
  shape(c, body, cookie);
  scaled((c) => face(c, 0, 0), .62, 0, -42)(c);
  dot(c, 0, 8, 6, red);
  dot(c, 0, 30, 6, green);
}

Painter stocking(Color color) => (c) {
  shape(
    c,
    Path()
      ..moveTo(-36, -44)
      ..lineTo(26, -44)
      ..lineTo(26, 14)
      ..quadraticBezierTo(70, 16, 66, 46)
      ..quadraticBezierTo(62, 68, 30, 68)
      ..lineTo(-12, 68)
      ..quadraticBezierTo(-40, 66, -36, 30)
      ..close(),
    color,
  );
  shape(c, box(-46, -70, 82, 34, 14), white);
};

void teddy(Canvas c) {
  for (final s in [-1.0, 1.0]) {
    shape(c, circle(s * 36, -58, 16), brown);
    shape(c, oval(s * 46, 16, 30, 46), brown);
    shape(c, oval(s * 30, 60, 42, 30), brown);
  }
  shape(c, oval(0, 26, 82, 80), brown);
  shape(c, oval(0, -30, 90, 78), brown);
  shape(c, oval(0, -14, 44, 32), const Color(0xFFF0D3AC), line: 5);
  dot(c, -20, -38, 6, ink);
  dot(c, 20, -38, 6, ink);
  dot(c, 0, -20, 7, ink);
  dot(c, 0, 28, 20, const Color(0xFFF0D3AC));
}

void ball(Canvas c) {
  c.save();
  c.clipPath(circle(0, 0, 62));
  dot(c, 0, 0, 62, yellow);
  c.drawPath(oval(-62, 0, 80, 150), Paint()..color = red);
  c.drawPath(oval(62, 0, 80, 150), Paint()..color = blue);
  c.restore();
  c.drawPath(circle(0, 0, 62), stroke(ink, 7));
  dot(c, -14, -34, 9, const Color(0xAAFFFFFF));
}

void drum(Canvas c) {
  shape(c, box(-60, -26, 120, 82, 18), red);
  c.drawPath(
    Path()
      ..moveTo(-54, 44)
      ..lineTo(-28, -8)
      ..lineTo(0, 44)
      ..lineTo(28, -8)
      ..lineTo(54, 44),
    stroke(yellow, 8),
  );
  shape(c, oval(0, -26, 124, 44), white);
  c.drawLine(const Offset(-50, -68), const Offset(-8, -32), stroke(ink, 9));
  c.drawLine(const Offset(50, -68), const Offset(8, -32), stroke(ink, 9));
}

void car(Canvas c) {
  shape(c, box(-38, -48, 74, 56, 22), const Color(0xFFDDF1FB));
  shape(c, box(-70, -10, 140, 48, 20), blue);
  for (final x in [-38.0, 38.0]) {
    shape(c, circle(x, 40, 21), ink);
    dot(c, x, 40, 9, yellow);
  }
}

void rocket(Canvas c) {
  shape(
    c,
    poly(const [Offset(-18, 44), Offset(0, 76), Offset(18, 44)]),
    orange,
  );
  for (final s in [-1.0, 1.0]) {
    shape(
      c,
      poly([Offset(s * 22, 6), Offset(s * 52, 50), Offset(s * 20, 44)]),
      red,
    );
  }
  shape(
    c,
    Path()
      ..moveTo(-28, 48)
      ..quadraticBezierTo(-46, -30, 0, -74)
      ..quadraticBezierTo(46, -30, 28, 48)
      ..close(),
    white,
  );
  shape(c, circle(0, -12, 15), blue, line: 6);
}

void holly(Canvas c) {
  for (final s in [-1.0, 1.0]) {
    c.save();
    c.translate(s * 36, 6);
    c.rotate(s * .45);
    shape(c, oval(0, 0, 84, 46), green);
    c.drawLine(const Offset(-26, 0), const Offset(26, 0), stroke(ink, 4));
    c.restore();
  }
  for (final (x, y) in [(-15.0, -16.0), (15.0, -16.0), (0.0, 8.0)]) {
    shape(c, circle(x, y, 17), red, line: 6);
  }
}

Painter mitten(Color color) => (c) {
  shape(
    c,
    Path.combine(
      PathOperation.union,
      box(-34, -64, 72, 106, 34),
      Path()..addPath(oval(0, 0, 34, 66), const Offset(-42, 6)),
    ),
    color,
  );
  shape(c, box(-40, 34, 84, 32, 14), white);
  scaled(snowflake, .42, 4, -14)(c);
};

void mug(Canvas c) {
  c.drawPath(oval(46, 10, 50, 56), stroke(ink, 26));
  c.drawPath(oval(46, 10, 50, 56), stroke(red, 12));
  shape(c, box(-54, -34, 100, 94, 20), red);
  shape(c, oval(-4, -34, 100, 30), const Color(0xFF7A4B32));
  shape(c, box(-32, -52, 28, 24, 8), white, line: 5);
  shape(c, box(0, -50, 28, 24, 8), white, line: 5);
  scaled(heart, .32, -4, 18)(c);
}

void moon(Canvas c) => shape(
  c,
  Path.combine(PathOperation.difference, circle(0, 0, 66), circle(34, -16, 54)),
  yellow,
);

void apple(Canvas c) {
  c.drawLine(const Offset(0, -36), const Offset(8, -64), stroke(wood, 10));
  shape(c, oval(30, -54, 40, 22), green, line: 5);
  shape(
    c,
    Path.combine(PathOperation.union, circle(-22, 6, 42), circle(22, 6, 42)),
    red,
  );
  dot(c, -34, -8, 9, const Color(0xAAFFFFFF));
}

void blueSnowflake(Canvas c) {
  shape(c, circle(0, 0, 68), blue);
  scaled(snowflake, .8)(c);
}

// ---- More characters ----

/// 200 x 260
Painter penguin({bool santaHat = false, Color scarf = blue}) => (c) {
  for (final s in [-1.0, 1.0]) {
    shape(c, oval(s * 36, 114, 58, 26), orange);
    shape(c, oval(s * 80, 40, 36, 96), ink);
  }
  shape(c, box(-76, -96, 152, 206, 74), const Color(0xFF5A5480));
  shape(c, oval(0, 40, 106, 120), white, line: 5);
  shape(c, oval(0, -34, 112, 80), white, line: 5);
  face(c, 0, -42, gap: 24, smile: false);
  shape(
    c,
    poly(const [Offset(-16, -32), Offset(16, -32), Offset(0, -8)]),
    orange,
    line: 5,
  );
  shape(c, box(-70, 6, 140, 24, 12), scarf);
  if (santaHat) scaled(redHat, .8, 0, -16)(c);
};

/// 220 x 340, a child in winter clothes.
Painter kid(Color coat, Color hat) => (c) {
  for (final s in [-1.0, 1.0]) {
    shape(c, box(s * 28 - 20, 108, 40, 52, 10), ink);
    shape(c, oval(s * 76, 56, 42, 82), coat);
    shape(c, circle(s * 82, 96, 18), hat);
  }
  shape(c, box(-68, 8, 136, 116, 40), coat);
  shape(c, circle(0, -48, 68), skin);
  face(c, 0, -40);
  shape(c, box(-58, 8, 116, 26, 13), hat);
  shape(
    c,
    Path()
      ..moveTo(-68, -68)
      ..quadraticBezierTo(-62, -140, 0, -140)
      ..quadraticBezierTo(62, -140, 68, -68)
      ..close(),
    hat,
  );
  shape(c, circle(0, -142, 20), white);
  shape(c, box(-76, -88, 152, 30, 15), white);
};

// ---- Scenery ----

/// 320 x 330
Painter house(Color wall, Color roof) => (c) {
  shape(c, box(60, -150, 44, 90, 4), const Color(0xFFC97B63));
  shape(c, box(-120, -30, 240, 190, 6), wall);
  shape(
    c,
    poly(const [Offset(-156, -26), Offset(0, -156), Offset(156, -26)]),
    roof,
  );
  c.drawPath(
    Path()
      ..moveTo(-130, -40)
      ..lineTo(0, -150)
      ..lineTo(130, -40),
    stroke(white, 18),
  );
  shape(c, box(-28, 54, 62, 106, 20), wood);
  dot(c, 20, 110, 6, yellow);
  for (final x in [-96.0, 52.0]) {
    shape(c, box(x, 14, 46, 46, 6), yellow, line: 6);
  }
  shape(c, circle(3, -76, 20), yellow, line: 6);
};

/// 330 x 330
Painter stall(Color color, List<Painter> goods) => (c) {
  for (final x in [-138.0, 138.0]) {
    c.drawLine(Offset(x, -90), Offset(x, 150), stroke(ink, 22));
    c.drawLine(Offset(x, -90), Offset(x, 150), stroke(wood, 10));
  }
  for (var i = 0; i < goods.length; i++) {
    scaled(goods[i], .52, (i - (goods.length - 1) / 2) * 84, 8)(c);
  }
  shape(c, box(-152, 48, 304, 108, 8), wood);
  c.drawLine(const Offset(-140, 100), const Offset(140, 100), stroke(ink, 4));
  for (var i = 0; i < 6; i++) {
    shape(
      c,
      Path()
        ..moveTo(-135 + i * 45.0, -150)
        ..lineTo(-90 + i * 45.0, -150)
        ..lineTo(-105 + i * 52.0, -60)
        ..arcToPoint(
          Offset(-157 + i * 52.0, -60),
          radius: const Radius.circular(26),
        )
        ..close(),
      i.isEven ? color : white,
      line: 6,
    );
  }
};

/// 100 x 330
void lamp(Canvas c) {
  c.drawLine(const Offset(0, -80), const Offset(0, 150), stroke(ink, 18));
  shape(c, box(-30, 140, 60, 22, 8), ink);
  dot(c, 0, -112, 58, const Color(0x55FFE28A));
  shape(c, box(-28, -146, 56, 66, 12), yellow);
  shape(
    c,
    poly(const [Offset(-40, -144), Offset(0, -170), Offset(40, -144)]),
    ink,
  );
}

/// 260 x 110
Painter sled(Color color) => (c) {
  for (final x in [-70.0, 60.0]) {
    c.drawLine(Offset(x, -10), Offset(x, 36), stroke(ink, 14));
  }
  c.drawPath(
    Path()
      ..moveTo(-116, 38)
      ..lineTo(80, 38)
      ..quadraticBezierTo(124, 34, 116, -8),
    stroke(ink, 16),
  );
  shape(c, box(-112, -34, 212, 30, 12), color);
};

/// 340 x 260
void fort(Canvas c) {
  for (var row = 0; row < 3; row++) {
    for (var i = 0; i < 4; i++) {
      final x = -160.0 + i * 80 + (row.isOdd ? -20 : 0);
      shape(c, box(x, 40 - row * 66.0, 80, 66, 16), white);
    }
  }
}

/// 340 x 260
void train(Canvas c) {
  shape(c, box(-140, -120, 124, 170, 12), red);
  shape(c, box(-112, -92, 68, 66, 8), const Color(0xFFDDF1FB));
  shape(c, box(-154, -138, 152, 26, 10), ink);
  shape(c, box(-20, -40, 156, 90, 30), green);
  shape(c, box(72, -104, 36, 66, 4), ink);
  shape(c, box(62, -118, 56, 22, 8), yellow);
  shape(c, circle(134, 4, 17), yellow);
  for (final x in [-94.0, -8.0, 80.0]) {
    shape(c, circle(x, 66, 34), ink);
    dot(c, x, 66, 14, yellow);
  }
}

/// 280 x 220
Painter wagon(Color color, [List<Painter>? load]) => (c) {
  for (final (i, p)
      in (load ?? [present(yellow), teddy, present(blue)]).indexed) {
    scaled(p, .72, 70.0 * (i - 1), -52)(c);
  }
  shape(c, box(-124, -20, 248, 78, 10), color);
  for (final x in [-70.0, 70.0]) {
    shape(c, circle(x, 66, 32), ink);
    dot(c, x, 66, 13, yellow);
  }
};

/// 260 x 170
void hay(Canvas c) {
  shape(c, box(-120, -70, 240, 145, 24), const Color(0xFFF2CE6B));
  for (final (x, y) in [
    (-80.0, -30.0),
    (-20.0, -44.0),
    (50.0, -24.0),
    (-50.0, 20.0),
    (20.0, 34.0),
    (76.0, 28.0),
  ]) {
    c.drawLine(
      Offset(x - 16, y),
      Offset(x + 16, y - 8),
      stroke(const Color(0xFFC79A3B), 6),
    );
  }
  for (final x in [-56.0, 56.0]) {
    c.drawLine(Offset(x, -66), Offset(x, 70), stroke(red, 9));
  }
}

/// 360 x 360
void fireplace(Canvas c) {
  shape(c, box(-150, -110, 300, 280, 8), const Color(0xFFC97B63));
  for (var y = -76.0; y < 160; y += 40) {
    c.drawLine(Offset(-144, y), Offset(144, y), stroke(cream, 4));
  }
  shape(c, box(-92, -10, 184, 180, 60), ink);
  for (final (r, color) in [(58.0, red), (40.0, orange), (22.0, yellow)]) {
    c.drawPath(
      Path()
        ..moveTo(0, 146 - r * 2.1)
        ..quadraticBezierTo(r * 1.5, 146 - r * .3, 0, 152)
        ..quadraticBezierTo(-r * 1.5, 146 - r * .3, 0, 146 - r * 2.1),
      Paint()..color = color,
    );
  }
  shape(c, box(-174, -146, 348, 42, 10), wood);
  for (final (x, color) in [(-112.0, green), (0.0, red), (112.0, blue)]) {
    scaled(stocking(color), .62, x, -62)(c);
  }
}

/// 460 x 210
void workbench(Canvas c) {
  for (final x in [-180.0, 180.0]) {
    shape(c, box(x - 18, -30, 36, 125, 4), wood);
  }
  shape(c, box(-224, -66, 448, 44, 10), const Color(0xFFC99264));
}

/// 330 x 300
Painter shelf(List<Painter> goods) => (c) {
  shape(c, box(-160, -145, 320, 290, 10), const Color(0xFFC99264));
  for (final y in [-132.0, 8.0]) {
    shape(c, box(-146, y, 292, 124, 6), const Color(0xFF8A5F43), line: 5);
  }
  for (var i = 0; i < goods.length; i++) {
    scaled(goods[i], .62, -92 + 92.0 * (i % 3), i < 3 ? -58 : 82)(c);
  }
};

/// 300 x 260
void sofa(Canvas c) {
  shape(c, box(-130, -100, 260, 150, 40), purple);
  shape(c, box(-110, 0, 220, 80, 20), const Color(0xFFBE98E6));
  shape(c, box(-150, -30, 56, 124, 26), purple);
  shape(c, box(94, -30, 56, 124, 26), purple);
}

/// 200 x 200
void chimney(Canvas c) {
  shape(c, box(-66, -60, 132, 160, 4), const Color(0xFFC97B63));
  for (final y in [-14.0, 26.0, 66.0]) {
    c.drawLine(Offset(-60, y), Offset(60, y), stroke(cream, 4));
  }
  shape(c, box(-82, -92, 164, 42, 16), white);
}
