import 'package:flame_audio/flame_audio.dart';

final Map<String, int> _lastPlayed = {};

// Plays assets/audio/<name>.wav, skipping repeats that are too close together
Future<void> playSfx(String name, {double volume = 0.5}) async {
  final now = DateTime.now().millisecondsSinceEpoch;
  if (now - (_lastPlayed[name] ?? 0) < 90) return;
  _lastPlayed[name] = now;
  try {
    await FlameAudio.play('$name.wav', volume: volume);
  } catch (_) {
    // a missing or blocked sound must never stop the game
  }
}