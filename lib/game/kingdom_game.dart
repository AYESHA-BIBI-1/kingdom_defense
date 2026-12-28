import 'dart:math';
import 'dart:ui';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'components/castle.dart';
import 'components/effects.dart';
import 'components/enemy.dart';
import 'components/enemy_type.dart';
import 'components/explosion.dart';
import 'components/game_map.dart';
import 'components/hud.dart';
import 'components/fx.dart';
import 'components/maps.dart';
import 'components/menus.dart';
import 'components/projectile.dart';
import 'components/soldier.dart';
import 'components/tower.dart';
import 'components/tower_type.dart';
import 'components/waves.dart';
import 'sfx.dart';
import 'sprites.dart';

class _Spawn {
  _Spawn(this.type, this.delay);
  final EnemyType type;
  final double delay;
}

class Level {
  const Level(this.name, this.health, this.speed, this.gold, this.lives, this.bonus);
  final String name;
  final double health, speed, bonus;
  final int gold, lives;
}

class KingdomGame extends FlameGame with TapCallbacks {
  late final GameMap gameMap;

  static const int startingGold = 150;
  static const int startingLives = 20;

  final List<Level> levels = const [
    Level('Easy', 0.7, 0.85, 220, 30, 0.75),
    Level('Medium', 1.0, 1.0, 160, 20, 1.0),
    Level('Hard', 1.5, 1.15, 140, 15, 1.5),
    Level('Extreme', 2.2, 1.3, 130, 8, 2.5),
  ];
  int level = 1;
  double meteorWait = 0;
  Level get mode => levels[level];
  Rect levelRect(int i) {
    final w = min(130.0, (size.x - 50) / 4);
    return Rect.fromLTWH(size.x / 2 - 2 * w - 12 + i * (w + 8), 12, w, 42);
  }

  Rect pauseMenuRect(int i) => Rect.fromCenter(
      center: Offset(size.x / 2, size.y / 2 - 70 + i * 70), width: 240, height: 56);
  Rect get meteorRect => Rect.fromLTWH(size.x - 104, 60, 90, 40);

  MapInfo currentMap = allMaps[0];

  int gold = startingGold;
  int lives = startingLives;
  int waveNumber = 0;
  bool started = false;
  bool userPaused = false;
  bool victory = false;
  String bannerText = '';
  double bannerTimer = 0;
  double shakeTimer = 0;
  double damageFlash = 0;
  final Random _rng = Random();

  // Hooks for login, leaderboard and saving
  VoidCallback? onLogout;
  VoidCallback? onLeaderboard;
  void Function(String mapName, int score, int wave, bool victory, int stars)?
      onGameFinished;
  String playerName = '';
  Map<String, int> bestScores = {};
  String saveStatus = '';
  int kills = 0;
  int score = 0;
  bool _resultSent = false;

  final List<TowerType> towerTypes = [
    TowerType.archer,
    TowerType.cannon,
    TowerType.frost,
    TowerType.fire,
    TowerType.gun,
    TowerType.soldier,
  ];
  TowerType selectedTower = TowerType.archer;
  Tower? selectedTowerObj;

  final List<_Spawn> _queue = [];
  // Extra monsters. The bear can be drawn in code, the rest need a picture.
  final List<EnemyType> _extras = [];
  double _spawnTimer = 0;
  bool _waveRunning = false;
  double _breakTimer = 3;

  bool get isGameOver => lives <= 0;
  int get finalScore => ((kills * 10 +
              waveNumber * 100 +
              (lives < 0 ? 0 : lives) * 25 +
              (victory ? 500 : 0)) *
          mode.bonus)
      .round();
  int get stars => victory
      ? (lives >= mode.lives * 0.75 ? 3 : (lives >= mode.lives * 0.4 ? 2 : 1))
      : 0;

  @override
  Color backgroundColor() => currentMap.grass;

  void loseLife(int amount) {
    lives -= amount;
    playSfx(lives <= 0 ? 'defeat' : 'life', volume: 0.9);
    shakeTimer = 0.25;
    damageFlash = 0.4;
  }

  @override
  void render(Canvas canvas) {
    if (shakeTimer > 0) {
      canvas.save();
      canvas.translate(
          (_rng.nextDouble() - 0.5) * 10, (_rng.nextDouble() - 0.5) * 10);
      super.render(canvas);
      canvas.restore();
    } else {
      super.render(canvas);
    }
  }

  @override
  Future<void> onLoad() async {
    gameMap = GameMap();
    add(gameMap);
    add(Castle(gameMap));
    add(Hud());
    add(Menus());
    try {
      fireSheet = await images.load('fx/fire.png');
    } catch (_) {
      // no picture: flames are drawn in code
    }
    for (final type in [
      EnemyType.bear,
      EnemyType.spider,
      EnemyType.snake,
      EnemyType.skull,
      EnemyType.minotaur,
    ]) {
      try {
        await images.load('enemies/${type.name.toLowerCase()}.png');
        _extras.add(type);
      } catch (_) {
        // picture not added yet, so this monster stays out of the game
      }
    }
  }

  // ----- Button positions -----
  Rect buttonRect(int index) {
    const h = 56.0;
    const gap = 10.0;
    final count = towerTypes.length;
    final w = min(150.0, (size.x - gap * (count + 1)) / count);
    final total = count * w + (count - 1) * gap;
    final left = (size.x - total) / 2 + index * (w + gap);
    return Rect.fromLTWH(left, size.y - h - 14, w, h);
  }

  Rect mapButtonRect(int index) {
    const w = 240.0;
    const h = 64.0;
    const gap = 24.0;
    final total = allMaps.length * w + (allMaps.length - 1) * gap;
    final left = (size.x - total) / 2 + index * (w + gap);
    return Rect.fromLTWH(left, size.y * 0.6, w, h);
  }

  Rect get pauseRect => Rect.fromLTWH(size.x - 104, 10, 90, 40);
  Rect get upgradeRect => Rect.fromLTWH(14, size.y - 136, 150, 56);
  Rect get sellRect => Rect.fromLTWH(14, size.y - 70, 150, 56);
  Rect get centerButtonRect => Rect.fromCenter(
      center: Offset(size.x / 2, size.y * 0.68), width: 240, height: 64);
  Rect get menuButtonRect => Rect.fromCenter(
      center: Offset(size.x / 2, size.y * 0.68 + 80), width: 240, height: 56);
  Rect get leaderboardButtonRect =>
      Rect.fromLTWH(size.x / 2 - 250, size.y * 0.6 + 82, 240, 52);
  Rect get logoutButtonRect =>
      Rect.fromLTWH(size.x / 2 + 10, size.y * 0.6 + 82, 240, 52);

  // ----- Game flow -----
  void _showBanner(String text) {
    bannerText = text;
    bannerTimer = 2.5;
  }

  void _startNextWave() {
    final wave = waves[waveNumber];
    waveNumber++;
    _queue.clear();
    for (final group in wave.groups) {
      for (var i = 0; i < group.count; i++) {
        _queue.add(_Spawn(group.type, i == 0 ? 1.0 : group.interval));
      }
    }
    // From wave 3, extra monsters join the end of each wave
    if (waveNumber >= 3) {
      for (final type in _extras) {
        for (var i = 0; i < (waveNumber >= 6 ? 2 : 1); i++) {
          _queue.add(_Spawn(type, 1.5));
        }
      }
    }
    _spawnTimer = 0;
    _waveRunning = true;
    _showBanner('Wave $waveNumber');
  }

  void resetGame() {
    for (final c in children.toList()) {
      if (c is Enemy ||
          c is Tower ||
          c is Soldier ||
          c is Projectile ||
          c is Explosion ||
          c is Burst ||
          c is Fx ||
          c is FloatingText) {
        c.removeFromParent();
      }
    }
    gold = mode.gold;
    lives = mode.lives;
    meteorWait = 0;
    waveNumber = 0;
    victory = false;
    userPaused = false;
    bannerTimer = 0;
    shakeTimer = 0;
    damageFlash = 0;
    kills = 0;
    score = 0;
    saveStatus = '';
    _resultSent = false;
    selectedTower = TowerType.archer;
    selectedTowerObj = null;
    _queue.clear();
    _spawnTimer = 0;
    _waveRunning = false;
    _breakTimer = 3;
  }

  void startMap(int index) {
    currentMap = allMaps[index];
    gameMap.setMap(currentMap);
    resetGame();
    started = true;
  }

  void backToMenu() {
    resetGame();
    started = false;
  }

  @override
  void update(double dt) {
    if (shakeTimer > 0) shakeTimer -= dt;
    if (damageFlash > 0) damageFlash -= dt;
    if (started && (isGameOver || victory) && !_resultSent) {
      _resultSent = true;
      score = finalScore;
      onGameFinished?.call(currentMap.name, score, waveNumber, victory, stars);
    }
    if (!started || userPaused || isGameOver || victory) {
      super.update(0); // everything stays visible but frozen
      return;
    }
    super.update(dt);
    if (meteorWait > 0) meteorWait -= dt;

    if (bannerTimer > 0) bannerTimer -= dt;

    if (!_waveRunning) {
      _breakTimer -= dt;
      if (_breakTimer <= 0) _startNextWave();
      return;
    }

    if (_queue.isNotEmpty) {
      _spawnTimer += dt;
      if (_spawnTimer >= _queue.first.delay) {
        final next = _queue.removeAt(0);
        _spawnTimer = 0;
        add(Enemy(gameMap, next.type));
      }
      return;
    }

    if (children.whereType<Enemy>().isEmpty) {
      _waveRunning = false;
      if (waveNumber >= waves.length) {
        victory = true;
        playSfx('victory', volume: 0.8);
      } else {
        gold += 20;
        _breakTimer = 5;
        _showBanner('Wave cleared!  +20 gold');
      }
    }
  }

  // ----- Input -----
  void _selectTower(Tower? tower) {
    selectedTowerObj?.selected = false;
    selectedTowerObj = tower;
    tower?.selected = true;
  }

  @override
  void onTapDown(TapDownEvent event) {
    final p = event.canvasPosition;
    final point = Offset(p.x, p.y);

    if (!started) {
      for (var i = 0; i < levels.length; i++) {
        if (levelRect(i).contains(point)) {
          level = i;
          return;
        }
      }
      if (leaderboardButtonRect.contains(point)) {
        onLeaderboard?.call();
        return;
      }
      if (logoutButtonRect.contains(point)) {
        onLogout?.call();
        return;
      }
      for (var i = 0; i < allMaps.length; i++) {
        if (mapButtonRect(i).contains(point)) {
          startMap(i);
          return;
        }
      }
      return;
    }

    if (isGameOver || victory) {
      if (centerButtonRect.contains(point)) {
        resetGame();
      } else if (menuButtonRect.contains(point)) {
        backToMenu();
      }
      return;
    }

    if (userPaused) {
      if (pauseMenuRect(0).contains(point) || pauseRect.contains(point)) {
        userPaused = false;
      } else if (pauseMenuRect(1).contains(point)) {
        resetGame();
      } else if (pauseMenuRect(2).contains(point)) {
        backToMenu();
      }
      return;
    }
    if (pauseRect.contains(point)) {
      userPaused = true;
      return;
    }
    if (meteorRect.contains(point)) {
      if (meteorWait <= 0) {
        meteorWait = 30;
        shakeTimer = 0.5;
        playSfx('explosion', volume: 1);
        for (final e in children.whereType<Enemy>().toList()) {
          add(Fx(e.position, const Color(0xFFFF6D00), 70));
          e.takeDamage(150);
        }
      }
      return;
    }

    final sel = selectedTowerObj;
    if (sel != null) {
      if (upgradeRect.contains(point)) {
        if (sel.canUpgrade && gold >= sel.upgradeCost) {
          gold -= sel.upgradeCost;
          sel.upgrade();
        }
        return;
      }
      if (sellRect.contains(point)) {
        gold += sel.sellValue;
        sel.removeFromParent();
        selectedTowerObj = null;
        return;
      }
    }

    for (var i = 0; i < towerTypes.length; i++) {
      if (buttonRect(i).contains(point)) {
        selectedTower = towerTypes[i];
        _selectTower(null);
        return;
      }
    }

    for (final t in children.whereType<Tower>()) {
      if (t.position.distanceTo(p) < t.size.x * 0.9) {
        _selectTower(t);
        return;
      }
    }

    _selectTower(null);

    final type = selectedTower;
    if (gold < type.cost) return;
    if (p.y > size.y - 90) return; // keep the bar area free

    // Soldiers stand on the road, towers beside it
    if (type == TowerType.soldier) {
      if (gameMap.isOnRoad(p)) {
        gold -= type.cost;
        add(Soldier(p.clone()));
      }
      return;
    }
    if (gameMap.isOnRoad(p)) return;

    final tooClose = children
        .whereType<Tower>()
        .any((t) => t.position.distanceTo(p) < gameMap.pathWidth * 1.3);
    if (tooClose) return;

    gold -= type.cost;
    add(Tower(p.clone(), type));
  }
}