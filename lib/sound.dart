import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Who says hello in the menu, with the ElevenLabs voice behind the recordings.
enum Character {
  santa('8JCUMl9Ev0c6NwL19LvI'),
  elf('ujcXHLWtGPYXnqBoMBgg');

  const Character(this.voiceId);

  final String voiceId;
}

class Sound {
  static bool musicMuted = false;
  static bool soundsMuted = false;
  static final _pools = <String, AudioPool>{};

  @visibleForTesting
  static void Function(String name)? onPlay;

  // Quiet enough that every sound effect stays clearly on top.
  static const _musicVolume = .22;
  static MusicPlaylist? _music;
  static bool _onScreen = false;

  static bool get musicWanted => _onScreen && !musicMuted;

  @visibleForTesting
  static void Function(String asset)? onGreet;

  static final _random = Random();
  static AudioPlayer? _voice;
  // A greeting asked for before the audio was ready.
  static String? _greeting;

  static Future<void> init() async {
    // A device without working audio must still run the game.
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      );
      // Before the effects and music, so the first greeting comes quickly.
      final voice = AudioPlayer();
      await voice.setReleaseMode(ReleaseMode.stop);
      _voice = voice;
      _say();
      for (final name in ['pop', 'chime', 'boop', 'win', 'puff', 'whistle']) {
        _pools[name] = await AudioPool.createFromAsset(
          path: '$name.wav',
          maxPlayers: 3,
        );
      }
      final music = AudioPlayer();
      await music.setReleaseMode(ReleaseMode.stop);
      await music.setVolume(_musicVolume);
      final playlist = _music = MusicPlaylist(music);
      music.onPlayerComplete.listen((_) => playlist.next());
      await playlist.update(musicWanted);
    } catch (e) {
      debugPrint('Sound disabled: $e');
    }
  }

  static void setMusicMuted(bool value) {
    musicMuted = value;
    _music?.update(musicWanted);
  }

  /// Music plays only while the game is visible.
  static void setOnScreen(bool value) {
    _onScreen = value;
    if (!value) stopGreeting();
    _music?.update(musicWanted);
  }

  static void greet() {
    if (soundsMuted) return;
    final who = Character.values[_random.nextInt(Character.values.length)];
    final asset = 'voices/${who.name}_${_random.nextInt(3) + 1}.mp3';
    onGreet?.call(asset);
    _greeting = asset;
    _say();
  }

  static void stopGreeting() {
    _greeting = null;
    _voice?.stop().catchError((Object e) => debugPrint('Voice failed: $e'));
  }

  static Future<void> _say() async {
    final voice = _voice;
    final asset = _greeting;
    if (voice == null || asset == null) return;
    _greeting = null;
    try {
      await voice.stop();
      await voice.play(AssetSource(asset));
    } catch (e) {
      debugPrint('Voice failed: $e');
    }
  }

  static void play(String name) {
    if (soundsMuted) return;
    onPlay?.call(name);
    _pools[name]?.start().then<void>(
      (_) {},
      onError: (Object e) => debugPrint('Sound failed: $e'),
    );
  }
}

/// Defer loading the first track until the game is visible and audible.
class MusicPlaylist {
  MusicPlaylist(this._player);

  static const _songs = [
    'jingle_bells',
    'silent_night',
    'we_wish_you',
    'o_tannenbaum',
  ];

  final AudioPlayer _player;
  int _song = 0;
  bool _ready = false;
  bool _loading = false;
  bool _wanted = false;

  Future<void> next() {
    _song = (_song + 1) % _songs.length;
    _ready = false;
    return update(_wanted);
  }

  Future<void> update(bool wanted) async {
    _wanted = wanted;
    if (_loading) return;
    try {
      if (!_ready) {
        if (!wanted) return;
        _loading = true;
        try {
          await _player.setSource(AssetSource('music/${_songs[_song]}.wav'));
          _ready = true;
        } finally {
          _loading = false;
        }
        // A parent may have muted the game during the load.
        if (!_wanted) return;
      }
      await (_wanted ? _player.resume() : _player.pause());
    } catch (e) {
      debugPrint('Music failed: $e');
    }
  }
}
