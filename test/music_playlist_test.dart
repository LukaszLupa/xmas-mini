import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swiateczna_przygoda/sound.dart';

class _Player extends Fake implements AudioPlayer {
  final tracks = <String>[];
  final loaded = Completer<void>();
  bool playing = false;

  @override
  Future<void> setSource(Source source) {
    tracks.add((source as AssetSource).path);
    return loaded.future;
  }

  @override
  Future<void> resume() async => playing = true;

  @override
  Future<void> pause() async => playing = false;
}

void main() {
  test('muted startup skips the asset and mute during loading wins', () async {
    final player = _Player();
    final music = MusicPlaylist(player);
    await music.update(false);
    expect(player.tracks, isEmpty);
    final first = music.update(true);
    await music.update(true);
    await music.update(false);
    player.loaded.complete();
    await first;
    expect(player.playing, isFalse);
    await music.update(true);
    expect(player.playing, isTrue);
    expect(player.tracks, hasLength(1));
    await music.update(false);
    expect(player.playing, isFalse);
    await music.next();
    expect(player.tracks, hasLength(1));
    await music.update(true);
    expect(player.tracks.toSet(), hasLength(2));
    expect(player.playing, isTrue);
  });
}
