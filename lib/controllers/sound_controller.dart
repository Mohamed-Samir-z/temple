import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Six sounds, nothing more, and never one per frame.
class GameSound {
  const GameSound._();

  static const String turn = 'audio/turn.wav';
  static const String light = 'audio/light.wav';
  static const String target = 'audio/target.wav';
  static const String block = 'audio/block.wav';
  static const String success = 'audio/success.wav';
  static const String ui = 'audio/ui.wav';
}

class SoundController {
  SoundController({this.enabled = true});

  bool enabled;

  final List<AudioPlayer> _pool = [];
  int _next = 0;

  Future<void> preload() async {
    if (_pool.isNotEmpty) return;
    for (var i = 0; i < 3; i++) {
      final player = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      _pool.add(player);
    }
  }

  Future<void> play(String asset) async {
    if (!enabled) return;
    try {
      await preload();
      final player = _pool[_next % _pool.length];
      _next++;
      await player.stop();
      await player.play(AssetSource(asset), volume: 0.7);
    } catch (error) {
      // Audio must never take the game down (silent device, web autoplay).
      debugPrint('sound failed: $error');
    }
  }

  Future<void> dispose() async {
    for (final player in _pool) {
      await player.dispose();
    }
    _pool.clear();
  }
}
