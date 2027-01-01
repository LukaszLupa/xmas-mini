import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show PathOperation;
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:shared_preferences/shared_preferences.dart';

import 'art.dart';
import 'festive.dart';
import 'levels.dart';
import 'picker.dart';
import 'pieces.dart';
import 'privacy.dart';
import 'props.dart';
import 'sound.dart';
import 'warehouse.dart';

class ChristmasGame extends FlameGame {
  final done = <int>{};

  /// The page of the menu shown, from 0.
  int page = 0;
  Component? scene;
  SharedPreferences? _prefs;
  final _fingers = <int, Touchable>{};
  Iris? _iris;
  final _background = Background();
  final _snow = Snow();

  @override
  Color backgroundColor() => const Color(0xFFBFE3F5);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..visibleGameSize = Vector2(1600, 900)
      ..position = Vector2(800, 450);
    // Losing saved stars must not stop a child from playing.
    try {
      final prefs = _prefs = await SharedPreferences.getInstance();
      done.addAll(
        prefs.getStringList('stars')?.map(int.parse) ??
            // Saved when the Santa jigsaw was still level 8 of 15.
            (prefs.getStringList('done') ?? [])
                .map(int.parse)
                .map((i) => i == 7 ? 12 : (i > 7 ? i - 1 : i)),
      );
      // 'muted' is the old single switch that covered both.
      final both = prefs.getBool('muted') ?? false;
      Sound.musicMuted = prefs.getBool('musicMuted') ?? both;
      Sound.soundsMuted = prefs.getBool('soundsMuted') ?? both;
    } catch (e) {
      debugPrint('Progress not loaded: $e');
    }
    final next = nextLevel;
    if (next != null) page = next ~/ MapScene.perPage;
    // Only now is it known whether the parent muted the game.
    Sound.setOnScreen(true);
    world.addAll([_background, _snow]);
    showMap();
  }

  /// The first level without a star.
  int? get nextLevel => List.generate(
    levels.length,
    (i) => i,
  ).where((i) => !done.contains(i)).firstOrNull;

  void showMap() {
    Sound.greet();
    _show(MapScene());
  }

  /// Without [board], a level with several boards lets the child choose one.
  void openLevel(int index, [int? board]) {
    page = index ~/ MapScene.perPage;
    final boards = levels[index];
    if (board == null && boards.length > 1) {
      _show(Picker(index));
    } else {
      _show(boards[board ?? 0]()..index = index);
    }
  }

  bool get _entering => !(_iris?.isRemoved ?? true);

  /// Opens a level, or the choice of its boards, through the tapped picture.
  void enter(Pic from, int index, [int? board]) {
    if (_entering) return;
    // A held home button must not bring the map back on the way.
    for (final t in _fingers.values) {
      t.up();
    }
    _fingers.clear();
    Sound.play('pop');
    from.press();
    world.add(
      _iris = Iris(from.position.clone(), () => openLevel(index, board)),
    );
  }

  void _show(Component next) {
    _fingers.clear();
    scene?.removeFromParent();
    // The warehouse walls and floor cover the entire camera view.
    _background.isVisible = _snow.isVisible = next is! WarehouseLevel;
    world.add(scene = next);
  }

  void completed(int index) {
    done.add(index);
    _prefs?.setStringList('stars', [for (final i in done) '$i']);
    showMap();
  }

  void toggleMusic() {
    Sound.setMusicMuted(!Sound.musicMuted);
    _prefs?.setBool('musicMuted', Sound.musicMuted);
    Sound.play('pop');
  }

  void toggleSounds() {
    Sound.soundsMuted = !Sound.soundsMuted;
    _prefs?.setBool('soundsMuted', Sound.soundsMuted);
    if (Sound.soundsMuted) Sound.stopGreeting();
    Sound.play('pop');
  }

  void showPrivacy() {
    Sound.play('pop');
    overlays.add(PrivacyOverlay.id);
  }

  void closePrivacy() => overlays.remove(PrivacyOverlay.id);

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    switch (state) {
      case AppLifecycleState.resumed:
        Sound.setOnScreen(true);
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        Sound.setOnScreen(false);
    }
  }

  void pointerDown(int finger, Offset at) {
    final current = scene;
    if (current == null || !current.isMounted || _entering) return;
    // The overlay takes its own taps; the map beneath must not.
    if (overlays.activeOverlays.isNotEmpty) return;
    if (current is Level) current.touched();
    final p = camera.globalToLocal(at.toVector2());
    for (final t
        in current.descendants(reversed: true).whereType<Touchable>()) {
      if (!t.touchable || !t.containsPoint(p)) continue;
      // A second finger on a held item is ignored.
      if (_fingers.containsValue(t)) return;
      _fingers[finger] = t;
      t.down(p);
      return;
    }
  }

  void pointerMove(int finger, Offset at) =>
      _fingers[finger]?.move(camera.globalToLocal(at.toVector2()));

  void pointerUp(int finger) => _fingers.remove(finger)?.up();
}

class MapScene extends Component
    with HasGameReference<ChristmasGame>, SceneArt {
  static const perPage = 8;

  /// The icons and arrows of the page shown.
  final _page = <TapPic>[];
  // Stars only change when the game returns to a new map.
  final _tiles = <int, Painter>{};

  static const _icons = <(Painter, double)>[
    (_sleepy, .42),
    (tree, .22),
    (_shadow, .4),
    (_sack, .55),
    (_balls, 1),
    (carrot, 1.1),
    (elf, .42),
    (_cards, .7),
    (sleigh, .3),
    (palette, 1),
    (_stickers, 1),
    (_maze, 1),
    (_piece, 1),
    (_lens, 1),
    (train, .48),
    (_machine, .85),
  ];

  static void _sleepy(Canvas c) => snowman(asleep: true)(c);
  static void _machine(Canvas c) => machine(red)(c);
  static void _shadow(Canvas c) => silhouette(reindeer)(c);
  static void _sack(Canvas c) => sack(red)(c);
  static void _balls(Canvas c) {
    scaled(snowball(48), 1, 0, 34)(c);
    scaled(snowball(34), 1, 0, -34)(c);
  }

  static void _cards(Canvas c) {
    for (final x in [-52.0, 52.0]) {
      shape(c, box(x - 46, -66, 92, 132, 14), red, line: 9);
      scaled(star(30), 1, x)(c);
    }
  }

  static void _stickers(Canvas c) {
    scaled(bauble(blue), .7, -38, 24)(c);
    scaled(star(44), 1, 34, -34)(c);
    scaled(heart, .5, 42, 48)(c);
  }

  static void _maze(Canvas c) {
    final walls = Path()
      ..moveTo(-66, 66)
      ..lineTo(-66, -66)
      ..lineTo(66, -66)
      ..lineTo(66, 66)
      ..lineTo(-22, 66)
      ..lineTo(-22, -22)
      ..lineTo(22, -22)
      ..lineTo(22, 22);
    c.drawPath(walls, stroke(ink, 24));
    c.drawPath(walls, stroke(green, 12));
  }

  static void _piece(Canvas c) {
    final knobs = Path.combine(
      PathOperation.union,
      circle(0, -54, 24),
      circle(54, 0, 24),
    );
    shape(
      c,
      Path.combine(PathOperation.union, box(-50, -50, 100, 100, 12), knobs),
      blue,
    );
  }

  static void _lens(Canvas c) {
    c.drawLine(const Offset(40, 40), const Offset(72, 72), stroke(ink, 30));
    shape(c, circle(-8, -8, 70), const Color(0xFFDDF1FB), line: 11);
    scaled(santa, .28, -10, 2)(c);
  }

  @override
  void onLoad() {
    addAll([Trees(), Garlands(), SantaFlight()]);
    _showPage();
    add(_muteButton(_note, () => Sound.musicMuted, 95, game.toggleMusic));
    add(_muteButton(_speaker, () => Sound.soundsMuted, 260, game.toggleSounds));
    add(_muteButton(_padlock, () => false, 805, game.showPrivacy));
  }

  void _showPage() {
    removeAll(_page);
    _page.clear();
    final next = game.nextLevel;
    final first = game.page * perPage;
    for (var i = first; i < min(first + perPage, _icons.length); i++) {
      final (icon, k) = _icons[i];
      final slot = i - first;
      late final TapPic node;
      node = TapPic(
        _tiles.putIfAbsent(
          i,
          () => recorded((c) {
            shape(c, circle(0, 0, 112), const Color(0xFFFFF6E3), line: 9);
            scaled(icon, k)(c);
            shape(c, circle(-84, 78, 34), blue, line: 6);
            text(c, '${i + 1}', -84, 78, 40, white);
            if (game.done.contains(i)) scaled(star(48), 1, 82, -80)(c);
          }),
        ),
        240,
        240,
        k: 1.05,
        x: 340 + 310.0 * (slot % 4),
        y: 230 + 310.0 * (slot ~/ 4),
        onTap: () => game.enter(node, i),
      );
      node.popIn(
        slot * .04,
        onDone: () {
          if (i != next) return;
          node.add(
            ScaleEffect.by(
              Vector2.all(1.1),
              EffectController(
                duration: .7,
                reverseDuration: .7,
                infinite: true,
              ),
            ),
          );
        },
      );
      _page.add(node);
    }
    if (game.page > 0) _page.add(_arrow(-1, 660));
    if (first + perPage < _icons.length) _page.add(_arrow(1, 940));
    addAll(_page);
  }

  TapPic _arrow(int step, double x) => TapPic(
    (c) {
      shape(c, circle(0, 0, 66), white, line: 9);
      shape(
        c,
        poly([
          Offset(34.0 * step, 0),
          Offset(-22.0 * step, -34),
          Offset(-22.0 * step, 34),
        ]),
        blue,
        line: 6,
      );
    },
    minTouch,
    minTouch,
    x: x,
    y: 800,
    onTap: () {
      // A second tap may land before this arrow is gone.
      final to = (game.page + step).clamp(0, (_icons.length - 1) ~/ perPage);
      if (to == game.page) return;
      game.page = to;
      Sound.play('pop');
      _showPage();
    },
  );

  static TapPic _muteButton(
    Painter icon,
    bool Function() muted,
    double y,
    void Function() onTap,
  ) => TapPic(
    (c) {
      shape(c, circle(0, 0, 54), white);
      icon(c);
      if (muted()) {
        c.drawLine(
          const Offset(-32, 32),
          const Offset(32, -32),
          stroke(red, 11),
        );
      }
    },
    minTouch,
    minTouch,
    x: 1500,
    y: y,
    onTap: onTap,
  );

  static void _note(Canvas c) {
    c.drawPath(
      Path()
        ..moveTo(-8, 18)
        ..lineTo(-8, -24)
        ..lineTo(26, -32)
        ..lineTo(26, 10),
      stroke(ink, 8),
    );
    shape(c, circle(-19, 19, 13), blue, line: 6);
    shape(c, circle(15, 11, 13), blue, line: 6);
  }

  /// Marks the parents' corner: the privacy policy behind a gate.
  static void _padlock(Canvas c) {
    c.drawArc(
      const Rect.fromLTWH(-18, -34, 36, 44),
      pi,
      pi,
      false,
      stroke(ink, 8),
    );
    c.drawLine(const Offset(-18, -12), const Offset(-18, 0), stroke(ink, 8));
    c.drawLine(const Offset(18, -12), const Offset(18, 0), stroke(ink, 8));
    shape(c, box(-28, -4, 56, 40, 8), yellow, line: 6);
  }

  static void _speaker(Canvas c) {
    shape(
      c,
      poly(const [
        Offset(-32, -12),
        Offset(-14, -12),
        Offset(6, -30),
        Offset(6, 30),
        Offset(-14, 12),
        Offset(-32, 12),
      ]),
      blue,
      line: 6,
    );
    if (!Sound.soundsMuted) {
      c.drawArc(
        const Rect.fromLTWH(-6, -22, 38, 44),
        -1,
        2,
        false,
        stroke(ink, 7),
      );
    }
  }
}
