import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import '../game/kingdom_game.dart';
import '../services/backend_service.dart';
import 'leaderboard_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final KingdomGame _game;

  @override
  void initState() {
    super.initState();
    // The game only knows these three hooks. Everything about the
    // cloud stays in this screen and in BackendService.
    _game = KingdomGame()
      ..onLogout = _logout
      ..onLeaderboard = _openLeaderboard
      ..onGameFinished = _saveResult;
    _loadPlayerData();
  }

  Future<void> _loadPlayerData() async {
    try {
      final name = await BackendService.username();
      final best = await BackendService.loadBestScores();
      if (!mounted) return;
      _game.playerName = name;
      _game.bestScores = best;
    } catch (_) {
      // Offline: the game is still playable, just without saved data.
    }
  }

  void _logout() {
    BackendService.signOut();
  }

  void _openLeaderboard() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
    );
  }

  Future<void> _saveResult(
    String mapName,
    int score,
    int wave,
    bool victory,
    int stars,
  ) async {
    _game.saveStatus = 'Saving your score...';
    try {
      await BackendService.submitResult(
        mapName: mapName,
        score: score,
        wave: wave,
        victory: victory,
        stars: stars,
      );
      _game.bestScores = await BackendService.loadBestScores();
      _game.saveStatus = 'Score saved to the leaderboard!';
    } catch (_) {
      _game.saveStatus = 'Could not save the score (are you offline?)';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: phoneView(GameWidget(game: _game)));
  }
}
// On short screens, draw the game larger and scale it down to fit
Widget phoneView(Widget game) => LayoutBuilder(
      builder: (context, box) {
        const minHeight = 420.0;
        if (box.maxHeight >= minHeight) return game;
        return FittedBox(
          child: SizedBox(
            width: minHeight * box.maxWidth / box.maxHeight,
            height: minHeight,
            child: game,
          ),
        );
      },
    );