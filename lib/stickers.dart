import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import 'art.dart';
import 'levels.dart';
import 'pieces.dart';
import 'props.dart';
import 'scenes.dart';
import 'sound.dart';

typedef StickerBoard = ({Painter picture, List<Painter> stickers});

final stickerBoards = <StickerBoard>[
  (
    picture: santaSleighBoard,
    stickers: [
      present(red),
      present(blue),
      scaled(sack(green), .55),
      star(66),
      moon,
      bell,
      candyCane,
      blueSnowflake,
      scaled(tree, .2),
      scaled(house(cream, green), .44),
    ],
  ),
  (
    picture: rudolfBoard,
    stickers: [
      scaled(carrot, .95),
      apple,
      heart,
      bell,
      holly,
      mitten(red),
      star(66),
      blueSnowflake,
      scaled(snowman(), .38),
      scaled(penguin(santaHat: true), .5, 0, 8),
    ],
  ),
  (
    picture: livingRoomBoard,
    stickers: [
      bauble(red),
      bauble(blue),
      bauble(purple),
      star(66),
      candyCane,
      gingerbread,
      stocking(green),
      present(red),
      present(yellow),
      mug,
    ],
  ),
  (
    picture: workshopBoard,
    stickers: [
      teddy,
      ball,
      drum,
      car,
      rocket,
      present(green),
      gingerbread,
      bell,
      scaled(penguin(), .52),
      scaled(train, .42),
    ],
  ),
];

/// Free play: stickers go anywhere on the board, the tick button ends it.
class Stickers extends Level {
  Stickers(this.board);

  final StickerBoard board;
  static final area = Rect.fromCenter(
    center: const Offset(720, 450),
    width: 1060,
    height: 800,
  );

  /// Placed stickers, the topmost last.
  final _placed = <Item>[];
  TapPic? _tick;

  @override
  Painter get picture => board.picture;
  @override
  Size get pictureSize => area.size;

  @override
  void build() {
    final image = bitmap(picture, 1060, 800, 1.5);
    add(
      Pic(
        (c) {
          shape(c, box(-544, -414, 1088, 828, 22), white, line: 9);
          image(c);
        },
        1088,
        828,
        x: area.center.dx,
        y: area.center.dy,
      ),
    );
    for (var i = 0; i < board.stickers.length; i++) {
      final item = _Sticker(
        bitmap(_sticker(board.stickers[i]), 170, 170),
        onDrop: _stick,
        x: i.isEven ? 1348 : 1508,
        y: 100 + 175.0 * (i ~/ 2),
      );
      items.add(item);
      add(item);
    }
  }

  /// A white rim makes the picture look cut out of paper.
  static Painter _sticker(Painter p) => (c) {
    // Reuse the same paths for all twelve offsets of the paper edge.
    final recorder = PictureRecorder();
    p(Canvas(recorder));
    final picture = recorder.endRecording();
    silhouette((canvas) {
      for (var i = 0; i < 12; i++) {
        final d = Offset.fromDirection(i * pi / 6, 7);
        canvas.save();
        canvas.translate(d.dx, d.dy);
        canvas.drawPicture(picture);
        canvas.restore();
      }
    }, white)(c);
    c.drawPicture(picture);
    picture.dispose();
  };

  void _stick(Item item) {
    final p = item.position;
    _placed.remove(item);
    if (!area.contains(p.toOffset())) {
      item.settle(item.home, 1, 10);
      Sound.play('boop');
    } else {
      final edge = area.deflate(70);
      _placed.add(item);
      item.settle(
        Vector2(
          p.x.clamp(edge.left, edge.right),
          p.y.clamp(edge.top, edge.bottom),
        ),
        1,
        10,
      );
      Sound.play('chime');
    }
    for (var i = 0; i < _placed.length; i++) {
      _placed[i].priority = 11 + i;
    }
    if (_tick == null && _placed.isNotEmpty) {
      add(_tick = tickButton(finish, 95, 780));
    }
  }

  @override
  Hint? nextHint() {
    final left = items.where((i) => !_placed.contains(i)).firstOrNull;
    if (left == null) return (_tick!.position, null);
    final i = items.indexOf(left);
    return (left.position, Vector2(340 + 190.0 * (i % 5), i < 5 ? 250 : 650));
  }
}

class _Sticker extends Item {
  _Sticker(Painter painter, {required super.onDrop, super.x, super.y})
    : super(painter, 150, 150, itemKey: 'sticker');

  /// Unlike other items, a sticker can be moved again.
  @override
  bool get touchable => true;
}
