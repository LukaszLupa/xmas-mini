import 'dart:io';
import 'dart:math';

import 'package:flame/extensions.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, SizedBox, Text;
import 'package:flame/components.dart' show Component;
import 'package:flutter/widgets.dart' show Paint;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:swiateczna_przygoda/art.dart';
import 'package:swiateczna_przygoda/coloring.dart';
import 'package:swiateczna_przygoda/festive.dart';
import 'package:swiateczna_przygoda/find_santa.dart';
import 'package:swiateczna_przygoda/game.dart';
import 'package:swiateczna_przygoda/levels.dart';
import 'package:swiateczna_przygoda/main.dart';
import 'package:swiateczna_przygoda/maze.dart';
import 'package:swiateczna_przygoda/picker.dart';
import 'package:swiateczna_przygoda/pieces.dart';
import 'package:swiateczna_przygoda/privacy.dart';
import 'package:swiateczna_przygoda/railway.dart';
import 'package:swiateczna_przygoda/sound.dart';
import 'package:swiateczna_przygoda/stickers.dart';
import 'package:swiateczna_przygoda/warehouse.dart';
import 'package:swiateczna_przygoda/warehouse_scenery.dart';

late ChristmasGame game;

Future<void> start(
  WidgetTester tester, {
  Size size = const Size(1280, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  game = ChristmasGame();
  await tester.pumpWidget(GameApp(game));
  await run(tester, .5);
}

Future<void> run(WidgetTester tester, double seconds) async {
  for (var t = 0.0; t < seconds; t += .05) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<Level> open(WidgetTester tester, int index, [int board = 0]) async {
  game.openLevel(index, board);
  await run(tester, .3);
  return game.scene! as Level;
}

Offset screen(Vector2 world) => game.camera.localToGlobal(world).toOffset();

Future<void> drag(WidgetTester tester, Vector2 from, Vector2 to) async {
  final finger = await tester.startGesture(screen(from));
  await finger.moveTo(screen((from + to) / 2));
  await finger.moveTo(screen(to));
  await finger.up();
  await run(tester, .5);
}

Future<void> follow(WidgetTester tester, Hint hint) async {
  final (from, to) = hint;
  if (to == null) {
    await tester.tapAt(screen(from));
    await run(tester, .5);
  } else {
    await drag(tester, from.clone(), to.clone());
  }
}

/// The warehouse after [wait] seconds.
Future<WarehouseLevel> warehouse(
  WidgetTester tester, [
  double wait = 10,
]) async {
  await start(tester);
  final level = await open(tester, 15) as WarehouseLevel;
  await run(tester, wait);
  return level;
}

final onSleigh = Vector2(1290, 560);

GiftPic lying(WarehouseLevel level) =>
    level.gifts.firstWhere((g) => g.gift.slot != null && !g.gift.held);

void load15(WarehouseLevel level) {
  for (var i = 0; i < 15; i++) {
    level.sleigh.put(blue);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Sound.musicMuted = false;
    Sound.soundsMuted = false;
  });

  final all = [
    for (var i = 0; i < levels.length; i++)
      for (var b = 0; b < levels[i].length; b++) (i, b),
  ];
  for (final (i, b) in all) {
    final name = 'level ${i + 1}, board ${b + 1}';
    testWidgets('$name can be finished by following the hints', (tester) async {
      await start(tester);
      final level = await open(tester, i, b);
      // Three belts produce 16 gifts in about 35 seconds.
      final maxMoves = level is WarehouseLevel ? 120 : 80;
      for (var moves = 0; !level.done && moves < maxMoves; moves++) {
        final hint = level.nextHint();
        // Wait for the next available move.
        if (hint == null) {
          await run(tester, .5);
        } else {
          await follow(tester, hint);
        }
      }
      expect(level.done, isTrue);
      await run(tester, level.finishTime + .5);
      expect(game.scene, isA<MapScene>());
      expect(game.done, {i});
      final saved = await SharedPreferences.getInstance();
      expect(saved.getStringList('stars'), ['$i']);
    });

    for (final size in const [
      Size(1280, 800),
      Size(915, 412),
      Size(1024, 768),
    ]) {
      testWidgets('$name fits $size with big enough targets', (tester) async {
        await start(tester, size: size);
        final level = await open(tester, i, b);
        for (final t in level.descendants().whereType<Touchable>()) {
          expect(t.size.x * t.scale.x, greaterThanOrEqualTo(minTouch));
          expect(t.size.y * t.scale.y, greaterThanOrEqualTo(minTouch));
          expect((Offset.zero & size).contains(screen(t.position)), isTrue);
        }
      });
    }
  }

  testWidgets('stars saved with 15 levels follow their levels', (tester) async {
    SharedPreferences.setMockInitialValues({
      'done': ['0', '7', '8', '13', '14'],
    });
    await start(tester);
    expect(game.done, {0, 12, 7, 13});
  });

  testWidgets('a wrong or missed drop goes home and can be tried again', (
    tester,
  ) async {
    await start(tester);
    final level = await open(tester, 3);
    final item = level.items.first;
    final wrong = level.spots.firstWhere((s) => s.key != item.itemKey);
    for (final target in [wrong.pos, Vector2(800, 330)]) {
      await drag(tester, item.home, target);
      expect(item.spot, isNull);
      expect(item.position.distanceTo(item.home), lessThan(1));
    }
    await follow(tester, level.nextHint()!);
    expect(item.spot, isNotNull);
  });

  testWidgets('a palm and a second finger do not disturb a drag', (
    tester,
  ) async {
    await start(tester);
    final level = await open(tester, 1);
    final item = level.items.first;
    final palm = await tester.startGesture(
      screen(Vector2(800, 850)),
      pointer: 11,
    );
    final finger = await tester.startGesture(screen(item.home), pointer: 12);
    final second = await tester.startGesture(screen(item.home), pointer: 13);
    await palm.moveTo(screen(Vector2(850, 850)));
    await finger.moveTo(screen(level.spots.first.pos));
    await second.moveTo(screen(Vector2(200, 800)));
    await second.up();
    await palm.up();
    expect(item.position.distanceTo(level.spots.first.pos), lessThan(40));
    await finger.up();
    expect(item.spot, isNotNull);
    await run(tester, .5);
  });

  testWidgets('the tree takes eight baubles and waits for the tick', (
    tester,
  ) async {
    await start(tester);
    final level = await open(tester, 1);
    expect(level.items, hasLength(8));
    for (var i = 0; i < 8; i++) {
      await follow(tester, level.nextHint()!);
    }
    await run(tester, 5);
    expect(level.done, isFalse);
    final tick = screen(Vector2(1500, 565));
    await tester.tapAt(tick);
    await tester.tapAt(tick);
    expect(level.done, isTrue);
    await run(tester, level.finishTime + .5);
    expect(game.scene, isA<MapScene>());
    expect(game.done, {1});
  });

  test('lamp modes', () {
    for (var i = 0; i < 7; i++) {
      expect(lampLit(LampMode.steady, i, 3.3), isTrue);
    }
    expect(lampLit(LampMode.blink, 0, .5), isTrue);
    expect(lampLit(LampMode.blink, 0, 1.5), isFalse);
    expect(lampLit(LampMode.alternate, 0, .5), isTrue);
    expect(lampLit(LampMode.alternate, 1, .5), isFalse);
    expect(lampLit(LampMode.alternate, 1, 1.5), isTrue);
    expect(
      [for (var i = 0; i < 7; i++) lampLit(LampMode.chase, i, .6)],
      [false, true, false, false, false, false, false],
    );
  });

  testWidgets('lamps change colour, switch off and change mode', (
    tester,
  ) async {
    await start(tester);
    final level = await open(tester, 1) as DressTree;
    expect(level.lamps.map((l) => l.color), [0, 1, 2, 3, 4, 5, 6]);
    final lamp = level.lamps.last;
    await tester.tapAt(screen(lamp.position));
    expect(lamp.color, 0);
    final power = screen(Vector2(1360, 730));
    final modes = screen(Vector2(1500, 730));
    await tester.tapAt(power);
    expect(level.lightsOn, isFalse);
    await tester.tapAt(modes);
    expect(level.lightsOn, isTrue);
    expect(level.mode, LampMode.blink);
    for (var i = 0; i < 3; i++) {
      await tester.tapAt(modes);
    }
    expect(level.mode, LampMode.steady);
  });

  testWidgets('lamps are hung, moved, tapped and taken off', (tester) async {
    await start(tester);
    final level = await open(tester, 1) as DressTree;
    final lamp = level.lamps.first;
    final lift = Vector2(0, -30);
    expect(lamp.spot, isNull);
    await drag(tester, lamp.home, Vector2(950, 500));
    expect(lamp.position.distanceTo(Vector2(950, 500) + lift), lessThan(1));
    await drag(tester, lamp.position.clone(), Vector2(1050, 600));
    final at = lamp.position.clone();
    expect(at.distanceTo(Vector2(1050, 600) + lift), lessThan(1));
    final finger = await tester.startGesture(screen(at));
    await finger.moveTo(screen(at + Vector2(8, 8)));
    await finger.up();
    await run(tester, .5);
    expect(lamp.color, 1);
    expect(lamp.spot, isNotNull);
    expect(lamp.position.distanceTo(at), lessThan(1));
    await drag(tester, at, Vector2(700, 300));
    expect(lamp.spot, isNull);
    expect(lamp.position.distanceTo(lamp.home), lessThan(1));
  });

  testWidgets('baubles stay where dropped, move and come off', (tester) async {
    await start(tester);
    final level = await open(tester, 1) as DressTree;
    final item = level.items.first;
    final lift = Vector2(0, -30);
    await drag(tester, item.home, Vector2(930, 500));
    expect(item.position.distanceTo(Vector2(930, 500) + lift), lessThan(1));
    await drag(tester, item.position.clone(), Vector2(1078, 650));
    expect(item.position.distanceTo(Vector2(1078, 650) + lift), lessThan(1));
    expect(level.spots.first.used, 1);
    expect(item.size.x * item.scale.x, greaterThanOrEqualTo(minTouch));
    await drag(tester, item.position.clone(), Vector2(700, 300));
    expect(item.spot, isNull);
    expect(level.spots.first.used, 0);
    expect(item.position.distanceTo(item.home), lessThan(1));
  });

  testWidgets('the tick appears once and locks the tree', (tester) async {
    await start(tester);
    final level = await open(tester, 1) as DressTree;
    final before = level.children.whereType<TapPic>().length;
    await drag(tester, level.lamps.first.home, Vector2(1000, 500));
    for (var i = 0; i < 8; i++) {
      await follow(tester, level.nextHint()!);
    }
    final item = level.items.last;
    final count = level.children.whereType<TapPic>().length;
    expect(count, before + 1);
    await drag(tester, item.position.clone(), Vector2(700, 300));
    expect(item.spot, isNull);
    await drag(tester, item.home, Vector2(1000, 500));
    expect(item.spot, isNotNull);
    expect(level.children.whereType<TapPic>().length, count);
    await tester.tapAt(screen(Vector2(1500, 565)));
    await run(tester, .2);
    expect(level.done, isTrue);
    final at = item.position.clone();
    await drag(tester, at, Vector2(700, 300));
    expect(item.position.distanceTo(at), lessThan(1));
  });

  testWidgets('tapping a hung bauble does not move it', (tester) async {
    await start(tester);
    final level = await open(tester, 1) as DressTree;
    final item = level.items.first;
    await drag(tester, item.home, Vector2(930, 500));
    final at = item.position.clone();
    for (var i = 0; i < 3; i++) {
      await tester.tapAt(screen(item.position));
      await run(tester, .5);
    }
    expect(item.spot, isNotNull);
    expect(item.position.distanceTo(at), lessThan(1));
    expect(level.spots.first.used, 1);
  });

  testWidgets('quick taps do not move a lamp', (tester) async {
    await start(tester);
    final level = await open(tester, 1) as DressTree;
    final lamp = level.lamps.first;
    await drag(tester, lamp.home, Vector2(950, 500));
    final at = lamp.position.clone();
    for (var i = 0; i < 8; i++) {
      await tester.tapAt(screen(lamp.position));
      await run(tester, .1);
    }
    await run(tester, .5);
    expect(lamp.position.distanceTo(at), lessThan(1));
  });

  testWidgets('a lamp tapped on its way home still gets there', (tester) async {
    await start(tester);
    final level = await open(tester, 1) as DressTree;
    final lamp = level.lamps.first;
    final finger = await tester.startGesture(screen(lamp.home));
    await finger.moveTo(screen(Vector2(700, 300)));
    await finger.up();
    await run(tester, .1);
    await tester.tapAt(screen(lamp.position));
    await run(tester, .5);
    expect(lamp.position.distanceTo(lamp.home), lessThan(1));
  });

  testWidgets('a bauble held while the tick is tapped still hangs', (
    tester,
  ) async {
    await start(tester);
    final level = await open(tester, 1) as DressTree;
    for (var i = 0; i < 8; i++) {
      await follow(tester, level.nextHint()!);
    }
    final item = level.items.last;
    final finger = await tester.startGesture(
      screen(item.position),
      pointer: 11,
    );
    await finger.moveTo(screen(Vector2(1000, 600)));
    await tester.tapAt(screen(Vector2(1500, 565)), pointer: 12);
    await finger.up();
    await run(tester, .5);
    expect(level.done, isTrue);
    expect(item.spot, isNotNull);
  });

  testWidgets('home works only when held', (tester) async {
    await start(tester);
    await open(tester, 0);
    final home = screen(Vector2(95, 95));
    await tester.tapAt(home);
    await run(tester, 1.5);
    expect(game.scene, isA<Level>());
    final finger = await tester.startGesture(home);
    await run(tester, 1.3);
    await finger.up();
    expect(game.scene, isA<MapScene>());
  });

  testWidgets('hammering memory cards never opens more than two', (
    tester,
  ) async {
    await start(tester);
    final level = await open(tester, 7) as Pairs;
    final a = level.cards.first;
    final others = level.cards.where((c) => c.value != a.value).toList();
    for (final c in [a, a, ...others]) {
      await tester.tapAt(screen(c.position));
    }
    expect(level.cards.where((c) => c.open), hasLength(2));
    await run(tester, 2);
    expect(level.cards.where((c) => c.open), isEmpty);
  });

  testWidgets('music stops when muted or in the background', (tester) async {
    await start(tester);
    expect(Sound.musicWanted, isTrue);
    final note = screen(Vector2(1500, 95));
    await tester.tapAt(note);
    expect(Sound.musicWanted, isFalse);
    game.lifecycleStateChange(AppLifecycleState.paused);
    game.lifecycleStateChange(AppLifecycleState.resumed);
    expect(Sound.musicWanted, isFalse);
    await tester.tapAt(note);
    expect(Sound.musicWanted, isTrue);
    game.lifecycleStateChange(AppLifecycleState.paused);
    expect(Sound.musicWanted, isFalse);
    game.lifecycleStateChange(AppLifecycleState.resumed);
    expect(Sound.musicWanted, isTrue);
  });

  testWidgets('the privacy policy opens only past the parental gate', (
    tester,
  ) async {
    const words = [
      'jeden',
      'dwa',
      'trzy',
      'cztery',
      'pięć',
      'sześć',
      'siedem',
      'osiem',
      'dziewięć',
    ];
    await start(tester);
    Future<String> openGate() async {
      await tester.tapAt(screen(Vector2(1500, 805)));
      await tester.pump();
      expect(game.overlays.isActive(PrivacyOverlay.id), isTrue);
      final ask = tester
          .widgetList<Text>(find.textContaining('dotknij liczby'))
          .single
          .data!;
      return ask.substring(ask.indexOf(': ') + 2, ask.length - 1);
    }

    // A wrong digit shuts the gate.
    var word = await openGate();
    final wrong = words.indexOf(word) == 0 ? 2 : 1;
    await tester.tap(find.text('$wrong'));
    await tester.pump();
    expect(game.overlays.isActive(PrivacyOverlay.id), isFalse);
    expect(game.scene, isA<MapScene>());

    word = await openGate();
    // Taps meant for the overlay never reach the map under it.
    await tester.tapAt(screen(Vector2(340, 230)));
    await run(tester, .5);
    expect(game.scene, isA<MapScene>());
    await tester.tap(find.text('${words.indexOf(word) + 1}'));
    await tester.pump();
    expect(find.textContaining('nie zbiera'), findsWidgets);

    await tester.tap(find.text('✕'));
    await tester.pump();
    expect(game.overlays.isActive(PrivacyOverlay.id), isFalse);
  });

  testWidgets('music and sounds are muted separately', (tester) async {
    final played = <String>[];
    Sound.onPlay = played.add;
    addTearDown(() => Sound.onPlay = null);
    await start(tester);
    final note = screen(Vector2(1500, 95));
    final speaker = screen(Vector2(1500, 260));

    await tester.tapAt(speaker);
    expect(Sound.soundsMuted, isTrue);
    expect(Sound.musicWanted, isTrue);
    expect(played, isEmpty);

    await tester.tapAt(speaker);
    played.clear();
    await tester.tapAt(note);
    expect(Sound.musicWanted, isFalse);
    expect(Sound.soundsMuted, isFalse);
    expect(played, ['pop']);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('musicMuted'), isTrue);
    expect(prefs.getBool('soundsMuted'), isFalse);
  });

  testWidgets('the old mute setting covers both until changed', (tester) async {
    SharedPreferences.setMockInitialValues({'muted': true});
    await start(tester);
    expect(Sound.musicMuted, isTrue);
    expect(Sound.soundsMuted, isTrue);
    await tester.tapAt(screen(Vector2(1500, 95)));

    await tester.pumpWidget(const SizedBox());
    await start(tester);
    expect(Sound.musicMuted, isFalse);
    expect(Sound.soundsMuted, isTrue);
  });

  testWidgets('greets on start and on every return to the menu', (
    tester,
  ) async {
    final greetings = <String>[];
    Sound.onGreet = greetings.add;
    addTearDown(() => Sound.onGreet = null);
    await start(tester);
    expect(greetings, hasLength(1));
    await open(tester, 0);
    expect(greetings, hasLength(1));
    game.showMap();
    expect(greetings, hasLength(2));
    for (final asset in greetings) {
      expect(asset, matches(r'^voices/(santa|elf)_[123]\.mp3$'));
    }
    for (final who in Character.values) {
      for (var i = 1; i <= 3; i++) {
        expect(File('assets/voices/${who.name}_$i.mp3').existsSync(), isTrue);
      }
    }
    Sound.soundsMuted = true;
    game.showMap();
    expect(greetings, hasLength(2));
  });

  testWidgets('system back does not close a level', (tester) async {
    await start(tester);
    await open(tester, 0);
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    await tester.binding.handlePopRoute();
    await run(tester, .3);
    expect(calls, isNot(contains('SystemNavigator.pop')));
    expect(game.scene, isA<Level>());
  });

  testWidgets('no present stays on the snow, even a held leftover', (
    tester,
  ) async {
    await start(tester);
    final level = await open(tester, 8);
    final leftover = level.items.firstWhere(
      (i) => !level.spots.any((s) => s.key == i.itemKey),
    );
    final finger = await tester.startGesture(
      screen(leftover.home),
      pointer: 21,
    );
    while (!level.done) {
      await follow(tester, level.nextHint()!);
    }
    await finger.moveTo(screen(Vector2(800, 700)));
    await finger.up();
    await run(tester, 4.2);
    expect(level.isMounted, isTrue);
    final presents = level.descendants().whereType<Pic>().where(
      (p) => level.items.any((i) => identical(i.painter, p.painter)),
    );
    expect(presents, isNotEmpty);
    for (final p in presents.where((p) => p.isMounted)) {
      expect(p.position.x > 1600 || p.position.y < 0, isTrue);
    }
    expect(presents.where((p) => p.isMounted), hasLength(3));
    await tester.tapAt(screen(leftover.home));
    expect(leftover.isMounted, isFalse);
  });

  test('levels have as many boards as designed', () {
    expect(
      [for (final l in levels) l.length],
      [...List.filled(9, 1), 6, 4, 1, 7, 10, 1, 1],
    );
    expect(stickerBoards.map((b) => b.stickers.length), everyElement(10));
  });

  test('the sleigh row is a random pattern with two different holes', () {
    final rows = <String>{};
    for (var seed = 0; seed < 1000; seed++) {
      final (:row, :tray) = sleighPuzzle(Random(seed));
      expect(row, hasLength(6));
      expect(tray, hasLength(3));
      final period = row[1] == row[0] || row[2] != row[0] ? 3 : 2;
      for (var i = period; i < 6; i++) {
        expect(row[i], row[i - period], reason: 'seed $seed');
      }
      expect(row[4], isNot(row[5]), reason: 'seed $seed');
      expect(tray, containsAll([row[4], row[5]]));
      final decoy = tray.firstWhere((c) => c != row[4] && c != row[5]);
      expect(row, isNot(contains(decoy)), reason: 'seed $seed');
      expect({red, blue, yellow, green}, containsAll(row.toSet()));
      rows.add(row.join());
    }
    expect(rows.length, greaterThan(10));
  });

  test('the elf can reach the present in 1000 random mazes', () {
    for (var seed = 0; seed < 1000; seed++) {
      final maze = Maze(MazeLevel.cols, MazeLevel.rows, Random(seed));
      final way = maze.path(MazeLevel.start, MazeLevel.goal);
      expect(way, isNotNull, reason: 'seed $seed');
      expect(way!.first, MazeLevel.start);
      expect(way.last, MazeLevel.goal);
      for (var i = 1; i < way.length; i++) {
        expect(maze.joined(way[i - 1], way[i]), isTrue);
      }
    }
  });

  testWidgets('one fast drag never takes the elf through a wall', (
    tester,
  ) async {
    await start(tester);
    for (var round = 0; round < 20; round++) {
      final level = await open(tester, 11) as MazeLevel;
      final elf = level.elfPic;
      final random = Random(round);
      final finger = await tester.startGesture(screen(elf.position));
      for (var i = 0; i < 15 && !level.done; i++) {
        final before = elf.cell;
        final to = Vector2(
          240 + random.nextDouble() * 1120,
          50 + random.nextDouble() * 800,
        );
        await finger.moveTo(screen(to));
        // Every step taken is between joined cells.
        var at = before;
        for (final step in elf.trail) {
          if (step == at) continue;
          expect(level.maze.joined(at, step), isTrue);
          at = step;
        }
        await run(tester, 1);
        expect(
          elf.position.distanceTo(MazeLevel.center(elf.cell)),
          lessThan(1),
        );
      }
      await finger.up();
      await run(tester, 4);
    }
  });

  test('following the steps brings the train home on 1000 random boards', () {
    final random = Random(7);
    final starts = <int>{}, goals = <int>{};
    for (var seed = 0; seed < 1000; seed++) {
      final railway = Railway(Random(seed));
      starts.add(railway.start.$2);
      goals.add(railway.goal.$2);
      // Whatever a child has laid before, the hints must still work.
      for (var i = 0; i < seed % 12; i++) {
        final cell = (random.nextInt(6), random.nextInt(4));
        railway.lay(Track.values[random.nextInt(2)], cell);
        if (random.nextBool()) railway.turn(cell);
      }
      var steps = 0;
      for (var s = railway.nextStep(); s != null; s = railway.nextStep()) {
        final (cell, (track, _)) = s;
        if (railway.tracks[cell]?.$1 == track) {
          railway.turn(cell);
        } else {
          expect(railway.lay(track, cell), isTrue);
        }
        expect(++steps, lessThan(80), reason: 'seed $seed');
      }
      final line = railway.line();
      expect(line.arrived, isTrue);
      expect(
        line.cells.where((c) => c.$2.$1 == Track.bridge),
        isNotEmpty,
        reason: 'seed $seed',
      );
    }
    expect(starts, {0, 1, 2, 3});
    expect(goals, {0, 1, 2, 3});
  });

  test('tracks lie on free land and never on the river', () {
    final railway = Railway(Random(1));
    for (var x = -1; x <= 6; x++) {
      for (var y = -1; y <= 4; y++) {
        final c = (x, y);
        final inside = x >= 0 && y >= 0 && x < 6 && y < 4;
        final end = c == railway.start || c == railway.goal;
        final land = railway.land[c];
        final free = inside && !end && land == null;
        expect(railway.lay(Track.straight, c), free);
        expect(railway.lay(Track.curve, c), free);
        expect(railway.lay(Track.bridge, c), isFalse);
      }
    }
  });

  test('spots are the free cells the held track can join', () {
    final railway = Railway(Random(1));
    final first = beside(railway.start, 0);
    expect(railway.spots(Track.straight), contains(first));
    railway.lay(Track.straight, first);
    expect(railway.spots(Track.straight), isNot(contains(first)));
    // Taken up, the track joins nothing where it was.
    final moving = railway.spots(Track.straight, first);
    railway.remove(first);
    // Only the cell it was taken from is free as well afterwards.
    expect([...moving, first], unorderedEquals(railway.spots(Track.straight)));
  });

  test('a bridge stands only while a track leads to the river', () {
    final railway = Railway(Random(1));
    final river = railway.land.keys.firstWhere(
      (c) =>
          railway.land[c] == Obstacle.river &&
          railway.fits(Track.straight, beside(c, 0)) &&
          railway.fits(Track.straight, beside(c, 2)),
    );
    for (final side in [0, 2]) {
      final bank = beside(river, side);
      railway.lay(Track.straight, bank);
      railway.tracks[bank] = (Track.straight, 1);
      railway.turn(bank);
      expect(railway.tracks[river], (Track.bridge, 0));
      // The child can neither turn nor take away the bridge itself.
      expect(railway.turn(river), isFalse);
      expect(railway.remove(river), isFalse);
      railway.turn(bank);
      expect(railway.tracks[river], isNull);
      railway.turn(bank);
      expect(railway.tracks[river], (Track.bridge, 0));
      expect(railway.remove(bank), isTrue);
      expect(railway.tracks, isEmpty);
    }
  });

  testWidgets('a failed ride keeps the tracks; nothing changes on the way', (
    tester,
  ) async {
    await start(tester);
    final level = await open(tester, 14) as TrainLevel;
    await follow(tester, level.nextHint()!);
    final cell = beside(level.railway.start, 0);
    final before = {...level.railway.tracks};
    expect(before.keys, contains(cell));
    expect(level.tray.keys, [Track.straight, Track.curve]);
    final home = level.train.place;
    // Another finger still holds a track when the train starts.
    final item = level.tray[Track.straight]!;
    final finger = await tester.startGesture(screen(item.home), pointer: 21);
    await tester.tapAt(screen(level.startButton.position), pointer: 22);
    expect(level.riding, isTrue);
    await finger.moveTo(screen(TrainLevel.center(cell)));
    await finger.up();
    await tester.tapAt(screen(TrainLevel.center(cell)));
    await drag(tester, level.tray[Track.curve]!.home, TrainLevel.center(cell));
    expect(level.riding, isTrue);
    expect(level.train.place, isNot(home));
    expect(level.railway.tracks, before);
    await run(tester, 5);
    expect(level.riding, isFalse);
    expect(level.done, isFalse);
    expect(level.train.place, home);
    expect(level.railway.tracks, before);
    await tester.tapAt(screen(TrainLevel.center(cell)));
    expect(level.railway.tracks, isNot(before));
  });

  testWidgets('the train whistles once and puffs only while it rides', (
    tester,
  ) async {
    final puffs = <String>[];
    var whistles = 0;
    Sound.onPlay = (name) {
      if (name == 'whistle') whistles++;
      if (name == 'puff') puffs.add(name);
    };
    addTearDown(() => Sound.onPlay = null);
    await start(tester);
    final level = await open(tester, 14) as TrainLevel;
    await follow(tester, level.nextHint()!);
    expect(puffs, isEmpty);
    expect(whistles, 0);
    await tester.tapAt(screen(level.startButton.position));
    await run(tester, .1);
    // Tapping again on the way does not whistle again.
    await tester.tapAt(screen(level.startButton.position));
    expect(puffs, hasLength(1));
    await run(tester, 5);
    expect(level.riding, isFalse);
    expect(puffs.length, greaterThan(4));
    puffs.clear();
    await run(tester, 1);
    expect(puffs, isEmpty);
    Sound.soundsMuted = true;
    await tester.tapAt(screen(level.startButton.position));
    await run(tester, 5);
    expect(puffs, isEmpty);
    expect(whistles, 1);
  });

  testWidgets('a bridge grows, and grows again after it was gone', (
    tester,
  ) async {
    await start(tester);
    final level = await open(tester, 14) as TrainLevel;
    final railway = level.railway;
    final bank = [
      for (final MapEntry(:key, :value) in railway.land.entries)
        if (value == Obstacle.river) ...[beside(key, 0), beside(key, 2)],
    ].firstWhere((c) => railway.fits(Track.straight, c));
    for (var i = 0; i < 2; i++) {
      railway.lay(Track.straight, bank);
      if (railway.tracks[bank]!.$2 == 1) railway.turn(bank);
      await run(tester, .3);
      expect(level.built.values.single, inExclusiveRange(0, 1));
      await run(tester, .5);
      expect(level.built.values.single, 1);
      railway.remove(bank);
      await run(tester, .1);
      expect(level.built, isEmpty);
    }
  });

  testWidgets('a laid track dragged off the board is removed', (tester) async {
    await start(tester);
    final level = await open(tester, 14) as TrainLevel;
    await follow(tester, level.nextHint()!);
    final cell = beside(level.railway.start, 0);
    // A bridge may have built itself next to the first track.
    final before = {...level.railway.tracks};
    expect(before.keys, contains(cell));
    final from = TrainLevel.center(cell);
    // Dropped where no track can lie, it stays as it was.
    await drag(tester, from, TrainLevel.center(level.railway.start));
    expect(level.railway.tracks, before);
    final to =
        [
          for (var x = 0; x < Railway.cols; x++)
            for (var y = 0; y < Railway.rows; y++) (x, y),
        ].firstWhere(
          (c) =>
              !before.containsKey(c) && level.railway.fits(before[cell]!.$1, c),
        );
    await drag(tester, from, TrainLevel.center(to));
    expect(level.railway.tracks[cell], isNull);
    expect(level.railway.tracks[to]?.$1, before[cell]!.$1);
    await drag(tester, TrainLevel.center(to), Vector2(1300, 450));
    expect(level.railway.tracks, isEmpty);
  });

  testWidgets('a level with several boards starts with a choice', (
    tester,
  ) async {
    await start(tester);
    for (final i in [9, 10, 12, 13]) {
      game.openLevel(i);
      await run(tester, .3);
      final cards = game.scene!.children.whereType<TapPic>().toList();
      expect(game.scene, isA<Picker>());
      expect(cards, hasLength(levels[i].length));
      for (final c in cards) {
        expect(min(c.size.x, c.size.y), greaterThanOrEqualTo(minTouch));
      }
      await tester.tapAt(screen(cards.last.position));
      await run(tester, 1.2);
      expect((game.scene! as Level).index, i);
    }
  });

  testWidgets('an area can be coloured again', (tester) async {
    await start(tester);
    final level = await open(tester, 9) as Coloring;
    final paints = level.children.whereType<TapPic>().toList();
    final at = screen(
      level.canvas.position + level.canvas.middles[0].$1.toVector2(),
    );
    for (final paint in paints.take(3)) {
      await tester.tapAt(screen(paint.position));
      await tester.tapAt(at);
    }
    expect(level.canvas.colors[0], const Color(0xFFFFCB47));
    expect(level.done, isFalse);
  });

  testWidgets('a sticker can be moved, and goes home when missed', (
    tester,
  ) async {
    await start(tester);
    final level = await open(tester, 10);
    final item = level.items.first;
    await drag(tester, item.home, Vector2(500, 300));
    expect(item.position.x, closeTo(500, 40));
    await drag(tester, item.position.clone(), Vector2(900, 600));
    expect(item.position.x, closeTo(900, 40));
    await drag(tester, item.position.clone(), Vector2(1430, 450));
    expect(item.position.distanceTo(item.home), lessThan(1));
    expect(level.done, isFalse);
  });

  testWidgets('only Santa finishes his board', (tester) async {
    await start(tester);
    for (var b = 0; b < santaScenes.length; b++) {
      final level = await open(tester, 13, b) as FindSanta;
      final santa = level.scene.santa;
      expect(level.things.length, inInclusiveRange(25, 40), reason: 'board $b');
      for (var x = 220.0; x < 1600; x += 90) {
        for (var y = 60.0; y < 900; y += 90) {
          final p = Vector2(x, y);
          if ((p - santa).x.abs() < 80 && (p - santa).y.abs() < 90) continue;
          await tester.tapAt(screen(p));
        }
      }
      expect(level.done, isFalse, reason: 'board $b');
      await tester.tapAt(screen(santa));
      expect(level.done, isTrue);
      await run(tester, 4);
    }
  });

  testWidgets('level icons pop in one by one', (tester) async {
    await start(tester);
    game.showMap();
    await run(tester, .3);
    // The two mute buttons come last and do not pop in.
    final icons = game.scene!.children.whereType<TapPic>().take(8).toList();
    expect(icons.first.scale.x, greaterThan(icons.last.scale.x));
    expect(icons.last.scale.x, 0);
    await run(tester, .8);
    for (final icon in icons.skip(1)) {
      expect(icon.scale.x, closeTo(1, .001));
    }
    // The suggested level pulses only now.
    await run(tester, .5);
    expect(icons.first.scale.x, greaterThan(1.01));
  });

  testWidgets('icons that are not visible yet cannot be tapped', (
    tester,
  ) async {
    await start(tester);
    game.showMap();
    await run(tester, .2);
    expect(game.scene!.isMounted, isTrue);
    await tester.tapAt(screen(Vector2(1270, 540)));
    await run(tester, 1.2);
    expect(game.scene, isA<MapScene>());
  });

  testWidgets('a tapped icon opens its level through the circle', (
    tester,
  ) async {
    await start(tester);
    await run(tester, 1);
    await tester.tapAt(screen(Vector2(340, 230)));
    await tester.tapAt(screen(Vector2(650, 230)));
    await run(tester, .4);
    expect(game.scene, isA<MapScene>());
    expect(game.world.children.whereType<Iris>(), hasLength(1));
    await run(tester, .8);
    expect((game.scene! as Level).index, 0);
    expect(game.world.children.whereType<Iris>(), isEmpty);
  });

  testWidgets('a tapped icon squashes and jumps', (tester) async {
    await start(tester);
    await run(tester, 1);
    final icon = game.scene!.children.whereType<TapPic>().elementAt(1);
    final y = icon.position.y;
    await tester.tapAt(screen(icon.position));
    await run(tester, .1);
    expect(icon.scale.y, lessThan(.95));
    expect(icon.position.y, lessThan(y - 5));
  });

  testWidgets('a held home button does not interrupt entering a board', (
    tester,
  ) async {
    await start(tester);
    game.openLevel(9);
    await run(tester, .3);
    final home = await tester.startGesture(
      screen(Vector2(95, 95)),
      pointer: 11,
    );
    await run(tester, .7);
    final card = game.scene!.children.whereType<TapPic>().last;
    await tester.tapAt(screen(card.position), pointer: 12);
    await run(tester, .5);
    expect(game.scene, isA<Picker>());
    await run(tester, 1);
    expect((game.scene! as Level).index, 9);
    await home.up();
  });

  testWidgets('the menu has garlands in two different corners', (tester) async {
    await start(tester);
    for (var i = 0; i < 10; i++) {
      game.showMap();
      await run(tester, .1);
      final garlands = game.scene!.children.whereType<Garlands>().single;
      expect(garlands.corners.toSet(), hasLength(2));
    }
  });

  testWidgets('garlands hang in the real corners, bulbs apart', (tester) async {
    await start(tester, size: const Size(915, 412));
    final garlands = game.scene!.children.whereType<Garlands>().single;
    final view = game.camera.visibleWorldRect;
    final canvas = TestRecordingCanvas();
    garlands.render(canvas);
    final moves = [
      for (final call in canvas.invocations)
        if (call.invocation.memberName == #translate)
          Offset(
            call.invocation.positionalArguments[0] as double,
            call.invocation.positionalArguments[1] as double,
          ),
    ];
    // Each garland moves to its corner first, then to its bulbs.
    final each = moves.length ~/ 2;
    for (final (i, (right, bottom)) in garlands.corners.indexed) {
      final [corner, ...bulbs] = moves.sublist(i * each, (i + 1) * each);
      expect(corner.dx, right ? view.right : view.left);
      expect(corner.dy, bottom ? view.bottom : view.top);
      expect(bulbs, isNotEmpty);
      for (final (j, a) in bulbs.indexed) {
        for (final b in bulbs.skip(j + 1)) {
          expect((a - b).distance, greaterThan(30));
        }
      }
    }
  });

  for (final size in const [Size(1280, 800), Size(915, 412)]) {
    testWidgets('Santa flies over the menu in an arc on $size', (tester) async {
      await start(tester, size: size);
      final santa = game.scene!.children.whereType<SantaFlight>().single;
      final view = game.camera.visibleWorldRect;
      expect(santa.flying, isFalse);
      while (!santa.flying) {
        await run(tester, .05);
      }
      final path = <Vector2>[];
      while (santa.flying) {
        path.add(santa.position.clone());
        await run(tester, .05);
      }
      expect(path.length * .05, closeTo(6, .2));
      expect(path.first.x, lessThan(view.left - 150));
      expect(path.last.x, greaterThan(view.right + 150));
      for (var i = 1; i < path.length; i++) {
        expect(path[i].x, greaterThan(path[i - 1].x));
      }
      final middle = path[path.length ~/ 2];
      expect(middle.y, lessThan(path.first.y - 100));
      expect(middle.y, lessThan(path.last.y - 100));
      var pause = 0.0;
      while (!santa.flying && pause < 30) {
        await run(tester, .05);
        pause += .05;
      }
      expect(pause, inInclusiveRange(14.8, 25.2));
    });
  }

  testWidgets('Santa flies behind the icons, in front of the scenery', (
    tester,
  ) async {
    await start(tester);
    final menu = game.scene!.children;
    final santa = menu.whereType<SantaFlight>().single;
    for (final button in menu.whereType<TapPic>()) {
      expect(santa.priority, lessThan(button.priority));
    }
    expect(
      santa.priority,
      greaterThan(menu.whereType<Trees>().single.priority),
    );
  });

  testWidgets('the level icons are 252 wide', (tester) async {
    await start(tester);
    final icons = game.scene!.children.whereType<TapPic>().where(
      (b) => b.size.x > 200,
    );
    expect(icons, hasLength(8));
    for (final icon in icons) {
      expect(icon.size.x, closeTo(252, .01));
    }
  });

  testWidgets('Santa does not block the icon under him', (tester) async {
    await start(tester);
    final santa = game.scene!.children.whereType<SantaFlight>().single;
    while (!santa.flying || santa.position.x < 650) {
      await run(tester, .05);
    }
    await tester.tapAt(screen(Vector2(650, 230)));
    await run(tester, 1.2);
    expect((game.scene! as Level).index, 1);
  });

  testWidgets('a missed gift returns, a delivered one makes the sleigh grow', (
    tester,
  ) async {
    final level = await warehouse(tester);
    final gift = lying(level);
    final place = gift.position.clone();
    final small = level.sleigh.scale.x;
    await drag(tester, place, Vector2(1000, 850));
    expect(gift.position.distanceTo(place), lessThan(1));
    await drag(tester, place, onSleigh);
    expect(level.sleigh.load, [gift.line.color]);
    expect(level.gifts, isNot(contains(gift)));
    await run(tester, .5);
    expect(level.sleigh.scale.x, greaterThan(small));
  });

  testWidgets('the finger takes the nearest gift', (tester) async {
    final level = await warehouse(tester, 40);
    for (final gift in level.gifts.where((g) => g.gift.slot != null).toList()) {
      final finger = await tester.startGesture(screen(gift.position));
      expect(level.gifts.where((g) => g.gift.held), [gift]);
      await finger.up();
      await run(tester, .5);
    }
  });

  testWidgets('Santa leaves once, comes back empty and brings the tick', (
    tester,
  ) async {
    final level = await warehouse(tester);
    final small = level.sleigh.scale.x;
    load15(level);
    await tester.tapAt(screen(Vector2(1180, 790)));
    await drag(tester, lying(level).position.clone(), Vector2(1000, 850));
    expect(level.sleigh.home, isTrue);
    expect(level.sleigh.load, hasLength(15));
    final held = lying(level);
    final place = held.position.clone();
    final finger = await tester.startGesture(screen(place), pointer: 31);
    await finger.moveTo(screen(onSleigh));
    final last = await tester.startGesture(
      screen(lying(level).position),
      pointer: 32,
    );
    await last.moveTo(screen(onSleigh));
    await last.up();
    expect(level.sleigh.home, isFalse);
    expect(level.nextHint(), isNull);
    await finger.up();
    expect(level.sleigh.load, hasLength(16));
    await run(tester, .5);
    expect(held.position.distanceTo(place), lessThan(1));
    expect(level.tick, isNull);
    final view = game.camera.visibleWorldRect;
    var away = 0.0;
    for (var t = 0.0; !level.sleigh.home && t < 10; t += .05) {
      await run(tester, .05);
      if (!view.overlaps(level.sleigh.toAbsoluteRect())) away += .05;
    }
    expect(away, inInclusiveRange(2, 3.5));
    expect(level.sleigh.home, isTrue);
    expect(level.sleigh.load, isEmpty);
    expect(level.sleigh.scale.x, closeTo(small, .01));
    expect(level.tick, isNotNull);
    await run(tester, 5);
    expect(level.done, isFalse);
    expect(level.sleigh.home, isTrue);
  });

  testWidgets('two fingers can carry two gifts', (tester) async {
    final level = await warehouse(tester, 15);
    final [a, b, ...] = level.gifts.where((g) => g.gift.slot != null).toList();
    final one = await tester.startGesture(screen(a.position), pointer: 41);
    final two = await tester.startGesture(screen(b.position), pointer: 42);
    await one.moveTo(screen(onSleigh));
    await two.moveTo(screen(onSleigh));
    await one.up();
    await two.up();
    expect(level.sleigh.load, hasLength(2));
  });

  testWidgets('the sleigh grows up to the sixteenth gift', (tester) async {
    final level = await warehouse(tester);
    load15(level);
    await run(tester, 1);
    expect(level.sleigh.scale.x, closeTo(.5 + .5 * 15 / 16, .01));
    await drag(tester, lying(level).position.clone(), onSleigh);
    await run(tester, .5);
    expect(level.sleigh.scale.x, closeTo(1, .01));
  });

  testWidgets('the sleigh keeps the colours in the order of adding', (
    tester,
  ) async {
    final level = await warehouse(tester, 10);
    for (final color in [green, blue, red]) {
      final gift = level.gifts.firstWhere(
        (g) => g.gift.slot != null && g.line.color == color,
      );
      await drag(tester, gift.position.clone(), onSleigh);
    }
    expect(level.sleigh.load, [green, blue, red]);
  });

  testWidgets('five elves walk both ways, two with gifts', (tester) async {
    final level = await warehouse(tester, 0);
    final walk = level.children.whereType<WalkingElves>().single;
    final before = walk.elves;
    await run(tester, .5);
    final steps = [for (var i = 0; i < 5; i++) walk.elves[i].x - before[i].x];
    expect(before, hasLength(5));
    expect(before.where((e) => e.carries), hasLength(2));
    expect(steps, everyElement(isNot(0)));
    expect(steps.any((s) => s > 0) && steps.any((s) => s < 0), isTrue);
  });

  for (final size in const [Size(1280, 800), Size(915, 412)]) {
    testWidgets('map icons do not overlap other buttons on $size', (
      tester,
    ) async {
      await start(tester, size: size);
      for (final page in [0, 1]) {
        game.page = page;
        game.showMap();
        await run(tester, 1);
        final pics = game.scene!.children.whereType<TapPic>().toList();
        expect(pics, hasLength(12));
        final areas = [
          for (final p in pics)
            Rect.fromCenter(
              center: p.position.toOffset(),
              width: p.size.x,
              height: p.size.y,
            ),
        ];
        for (final (i, a) in areas.indexed) {
          expect(a.width, greaterThanOrEqualTo(minTouch));
          for (final b in areas.skip(i + 1)) {
            expect(a.overlaps(b), isFalse);
          }
        }
      }
    });
  }

  List<TapPic> pics() => game.scene!.children.whereType<TapPic>().toList();

  Future<void> tapAt(WidgetTester tester, double x, double y) async {
    await tester.tapAt(screen(Vector2(x, y)));
    await run(tester, 1);
  }

  testWidgets('arrows turn the pages and stop at the ends', (tester) async {
    await start(tester);
    await run(tester, 1);
    final santa = game.scene!.children.whereType<SantaFlight>().single;
    expect(pics(), hasLength(12)); // 8 icons, 1 arrow, 2 mute buttons, padlock
    await tapAt(tester, 660, 800);
    expect(game.page, 0);
    await tapAt(tester, 940, 800);
    expect(game.page, 1);
    expect(pics(), hasLength(12));
    await tapAt(tester, 940, 800);
    expect(game.page, 1);
    expect(game.scene!.children.whereType<SantaFlight>().single, same(santa));
    await tapAt(tester, 340, 230);
    expect((game.scene! as Level).index, 8);
  });

  testWidgets('quick taps on an arrow do not double the icons', (tester) async {
    await start(tester);
    await run(tester, 1);
    for (var i = 0; i < 3; i++) {
      await tester.tapAt(screen(Vector2(940, 800)));
    }
    await run(tester, 1);
    expect(game.page, 1);
    expect(pics(), hasLength(12));
  });

  testWidgets('the menu returns to the page of the last level', (tester) async {
    await start(tester);
    await open(tester, 12);
    game.showMap();
    await run(tester, .3);
    expect(game.page, 1);
  });

  testWidgets('the game starts on the first unfinished page', (tester) async {
    SharedPreferences.setMockInitialValues({
      'stars': [for (var i = 0; i < 8; i++) '$i'],
    });
    await start(tester);
    expect(game.page, 1);
  });

  testWidgets('with everything finished the game starts on page one', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'stars': [for (var i = 0; i < 16; i++) '$i'],
    });
    await start(tester);
    expect(game.page, 0);
  });

  /// Fills of the shapes drawn by [c] in one frame.
  List<int> fills(Component c) {
    final canvas = TestRecordingCanvas();
    c.render(canvas);
    return [
      for (final call in canvas.invocations)
        if (call.invocation.memberName == #drawPath)
          (call.invocation.positionalArguments[1] as Paint).color.toARGB32(),
    ];
  }

  testWidgets('presents are drawn as ready images, not shape by shape', (
    tester,
  ) async {
    final level = await warehouse(tester);
    expect(fills(level.gifts.first), isEmpty);
    final empty = fills(level.sleigh).length;
    for (var i = 0; i < 15; i++) {
      level.sleigh.put(red);
    }
    expect(fills(level.sleigh), hasLength(empty));
  });

  testWidgets('every made gift is shown and the lamp blinks from five', (
    tester,
  ) async {
    final level = await warehouse(tester, 0);
    final green = level.lines.last;
    final lamp = level.children.where((c) => c.priority == 12).last;
    bool lit() => fills(lamp).contains(0xFFFF4040);
    while (!green.warning) {
      expect(lit(), isFalse);
      await run(tester, .1);
    }
    expect(level.gifts.map((g) => g.gift).toSet(), {
      for (final line in level.lines) ...line.gifts,
    });
    expect(level.gifts.length, greaterThan(10));
    final seen = <bool>{};
    for (var i = 0; i < 25; i++) {
      seen.add(lit());
      await run(tester, .1);
    }
    expect(seen, {true, false});
  });

  testWidgets('with a full zone a missed belt gift goes back to the belt', (
    tester,
  ) async {
    final level = await warehouse(tester, 75);
    final line = level.lines.first;
    expect(line.full, isTrue);
    final gift = level.gifts.firstWhere(
      (g) => g.line == line && g.gift.slot == null,
    );
    final place = gift.position.clone();
    await drag(tester, place, Vector2(1000, 850));
    expect(gift.position.distanceTo(place), lessThan(1));
    expect(line.count, 10);
  });

  testWidgets('belts keep moving and each batch of 16 triggers a flight', (
    tester,
  ) async {
    final level = await warehouse(tester);
    load15(level);
    final moved = level.lines.first.moved;
    await drag(tester, lying(level).position.clone(), onSleigh);
    var flight = .5; // Time advanced by drag().
    while (!level.sleigh.home && flight < 15) {
      await run(tester, .1);
      flight += .1;
    }
    expect(flight, closeTo(5.5, .3));
    expect(level.lines.first.moved, greaterThan(moved + 150));
    final tick = level.tick!;
    expect(level.nextHint(), (tick.position, null));
    load15(level);
    expect(level.sleigh.home, isTrue);
    await drag(tester, lying(level).position.clone(), onSleigh);
    expect(level.sleigh.home, isFalse);
    await run(tester, 5.5);
    expect(level.sleigh.home, isTrue);
    expect(level.sleigh.load, isEmpty);
    expect(level.tick, same(tick));
  });

  testWidgets('hints keep pointing to gifts after three deliveries', (
    tester,
  ) async {
    final level = await warehouse(tester, 20);
    for (var i = 0; i < 3; i++) {
      expect(level.nextHint()!.$2, isNotNull);
      await follow(tester, level.nextHint()!);
      expect(level.sleigh.load, hasLength(i + 1));
    }
    expect(level.nextHint()!.$2, onSleigh);
  });
}
