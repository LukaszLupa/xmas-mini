import 'dart:math';

import 'package:flutter/painting.dart';

import 'art.dart';
import 'props.dart';

const daySky = Color(0xFF9FD0F0);
const nightSky = Color(0xFF3F4C8C);
const snowColor = Color(0xFFF4FAFF);

/// A clipped [w] x [h] picture filled with [back].
Painter framed(double w, double h, Color back, Painter inside) => (c) {
  final all = Rect.fromCenter(center: Offset.zero, width: w, height: h);
  c.save();
  c.clipRect(all);
  c.drawRect(all, Paint()..color = back);
  inside(c);
  c.restore();
};

void hill(Canvas c, double x, double top, double w, Color color) => c.drawPath(
  Path()..addOval(Rect.fromLTWH(x - w / 2, top, w, w * .7)),
  Paint()..color = color,
);

void ground(Canvas c, double top, Color color) =>
    c.drawRect(Rect.fromLTRB(-1100, top, 1100, 900), Paint()..color = color);

/// Stars or snowflakes scattered over the top part of a picture.
void sprinkle(Canvas c, double w, double top, double bottom, int n) {
  final random = Random(5);
  for (var i = 0; i < n; i++) {
    dot(
      c,
      (random.nextDouble() - .5) * w,
      top + random.nextDouble() * (bottom - top),
      2.5 + random.nextDouble() * 4,
      const Color(0xDDFFFFFF),
    );
  }
}

/// A string of coloured lights hanging between two points of equal height.
void lights(Canvas c, double from, double to, double y) {
  const colors = [red, yellow, green, blue];
  final n = ((to - from) / 70).round();
  final line = Path()..moveTo(from, y);
  for (var i = 0; i < n; i++) {
    final x = from + (to - from) * (i + 1) / n;
    line.quadraticBezierTo(x - (to - from) / n / 2, y + 26, x, y);
  }
  c.drawPath(line, stroke(ink, 5));
  for (var i = 0; i < n; i++) {
    final x = from + (to - from) * (i + .5) / n;
    shape(c, oval(x, y + 26, 20, 28), colors[i % 4], line: 4);
  }
}

// ---- Puzzle pictures, 640 x 640 ----

final snowmanPicture = framed(640, 640, daySky, (c) {
  hill(c, -200, 60, 700, const Color(0xFFD5E6F6));
  ground(c, 190, snowColor);
  scaled(tree, .5, -215, 60)(c);
  scaled(tree, .4, 235, 90)(c);
  scaled(snowman(), 1.5, 10, 10)(c);
  scaled(present(red), .9, -190, 240)(c);
  scaled(penguin(), .7, 220, 210)(c);
  sprinkle(c, 640, -310, 0, 24);
});

final rudolfPicture = framed(640, 640, nightSky, (c) {
  sprinkle(c, 640, -310, 60, 40);
  scaled(moon, 1.1, 220, -215)(c);
  ground(c, 180, snowColor);
  scaled(tree, .42, -235, 80)(c);
  scaled(reindeer, 1.5, 0, 20)(c);
  dot(c, 0, 17, 70, const Color(0x44FF6B6B));
  scaled(carrot, .8, 230, 240)(c);
  scaled(holly, 1, -225, 260)(c);
});

final elfPicture = framed(640, 640, const Color(0xFFFFE2B8), (c) {
  ground(c, 190, const Color(0xFFE0B083));
  lights(c, -340, 340, -270);
  scaled(shelf([ball, teddy, drum, car, rocket, bell]), .8, -190, -70)(c);
  scaled(elf, 1.45, 90, 10)(c);
  scaled(present(blue), 1.2, -210, 210)(c);
  scaled(present(red), 1, 255, 230)(c);
  scaled(present(yellow), .8, -90, 255)(c);
});

final sleighPicture = framed(640, 640, nightSky, (c) {
  sprinkle(c, 640, -310, 160, 50);
  shape(c, circle(130, -130, 130), const Color(0xFFFFE9A8), line: 8);
  hill(c, 0, 190, 1100, snowColor);
  scaled(house(cream, red), .5, -210, 200)(c);
  scaled(house(const Color(0xFFBFE3C7), blue), .45, 0, 205)(c);
  scaled(tree, .22, 130, 210)(c);
  scaled(tree, .26, 240, 215)(c);
  scaled(santa, .72, -165, -105)(c);
  scaled(sack(green), .45, -248, -60)(c);
  scaled(sleigh, .72, -142, -15)(c);
  scaled(reindeer, .75, 190, -40)(c);
});

final cottagePicture = framed(640, 640, const Color(0xFF7FA6DE), (c) {
  sprinkle(c, 640, -310, 60, 40);
  hill(c, 220, 60, 700, const Color(0xFFD5E6F6));
  ground(c, 200, snowColor);
  scaled(tree, .52, 225, 60)(c);
  scaled(house(cookie, red), 1.45, -70, 10)(c);
  scaled(candyCane, 1.1, -270, 190)(c);
  scaled(gingerbread, 1.5, 120, 215)(c);
  scaled(present(green), .9, 250, 250)(c);
  scaled(star(42), 1, 225, -190)(c);
});

final penguinPicture = framed(640, 640, const Color(0xFFBFE3F5), (c) {
  hill(c, -240, 0, 620, const Color(0xFFE3F0FB));
  hill(c, 260, 30, 620, const Color(0xFFD5E6F6));
  ground(c, 170, const Color(0xFFA9D8F2));
  c.drawPath(oval(0, 260, 560, 90), Paint()..color = const Color(0x77FFFFFF));
  lights(c, -340, 340, -280);
  scaled(penguin(santaHat: true), 1.5, 0, 30)(c);
  scaled(penguin(scarf: red), 1, -215, 110)(c);
  scaled(penguin(scarf: green), .95, 215, 115)(c);
  scaled(blueSnowflake, .8, -215, -150)(c);
  scaled(blueSnowflake, .7, 215, -160)(c);
});

// ---- Sticker boards, 1060 x 800 ----

final santaSleighBoard = framed(1060, 800, nightSky, (c) {
  sprinkle(c, 1060, -390, 200, 70);
  shape(c, circle(-360, -240, 95), const Color(0xFFFFE9A8), line: 8);
  hill(c, -250, 230, 900, const Color(0xFFDCE8F7));
  hill(c, 330, 250, 900, snowColor);
  scaled(house(cream, red), .5, -380, 300)(c);
  scaled(house(const Color(0xFFBFE3C7), blue), .46, -160, 305)(c);
  scaled(tree, .28, 120, 280)(c);
  scaled(tree, .32, 420, 290)(c);
  scaled(santa, 1.15, -180, -120)(c);
  scaled(sleigh, 1.15, -150, 30)(c);
  c.drawLine(const Offset(80, 30), const Offset(260, 10), stroke(ink, 9));
  scaled(reindeer, 1.05, 320, -20)(c);
});

final rudolfBoard = framed(1060, 800, daySky, (c) {
  hill(c, -300, 20, 900, const Color(0xFFD5E6F6));
  hill(c, 350, 60, 900, const Color(0xFFE3F0FB));
  ground(c, 210, snowColor);
  scaled(tree, .62, -390, 40)(c);
  scaled(tree, .5, 410, 80)(c);
  scaled(tree, .36, 240, 90)(c);
  scaled(reindeer, 2, -20, 10)(c);
  dot(c, -20, 6, 95, const Color(0x33FF4B4B));
  scaled(snowPile, .7, 390, 320)(c);
  scaled(snowPile, .6, -400, 330)(c);
  sprinkle(c, 1060, -390, 100, 50);
});

final livingRoomBoard = framed(1060, 800, const Color(0xFFFFDDB8), (c) {
  for (var x = -500.0; x < 540; x += 90) {
    c.drawLine(
      Offset(x, -400),
      Offset(x, 230),
      stroke(const Color(0x55FFFFFF), 22),
    );
  }
  ground(c, 230, const Color(0xFFC99264));
  shape(c, oval(60, 330, 640, 110), red, line: 6);
  shape(c, box(-460, -310, 200, 220, 12), nightSky, line: 12);
  scaled(moon, .8, -350, -210)(c);
  c.drawLine(const Offset(-360, -310), const Offset(-360, -90), stroke(ink, 9));
  scaled(fireplace, 1.05, 350, 80)(c);
  scaled(sofa, 1, -350, 150)(c);
  scaled(tree, .92, 10, -10)(c);
  scaled(star(46), 1, 10, -320)(c);
});

final workshopBoard = framed(1060, 800, const Color(0xFFFFE2B8), (c) {
  ground(c, 220, const Color(0xFFD9A877));
  lights(c, -550, 550, -365);
  scaled(shelf(const []), 1.05, -330, -130)(c);
  scaled(shelf(const []), 1.05, 340, -130)(c);
  shape(c, box(-95, -290, 190, 180, 14), nightSky, line: 12);
  sprinkle(c, 160, -270, -130, 16);
  scaled(elf, 1.05, -140, 90)(c);
  scaled(elfIn(red, green), 1.05, 150, 90)(c);
  scaled(workbench, 1.5, 0, 250)(c);
});
