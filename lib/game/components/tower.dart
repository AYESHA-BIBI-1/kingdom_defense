import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import '../kingdom_game.dart';
import '../sfx.dart';
import '../sprites.dart';
import 'effects.dart';
import 'enemy.dart';
import 'projectile.dart';
import 'tower_type.dart';

class Tower extends PositionComponent with HasGameReference<KingdomGame> {
  Tower(Vector2 pos, this.type)
      : invested = type.cost,
        super(position: pos, anchor: Anchor.center) {
    scale = Vector2.all(0.01); // starts tiny and pops up when built
  }

  static const int maxLevel = 3;

  final TowerType type;
  int level = 1;
  int invested;
  bool selected = false;

  late double _baseRange;
  double _cooldown = 0;
  double _showRange = 2.5;
  double _buildAnim = 0;
  double _kick = 0;
  double _aim = -pi / 2;
  double _t = 0;
  Sprite? _sprite;

  bool get _isCannon => type.splashFactor > 0;
  bool get _isFrost => type.slowFactor > 0;
  bool get _isFire => type.burnDps > 0;
  bool get _isGun => type.name == 'Gun';

  String get _spritePath => _isFrost
      ? 'buildings/monastery.png'
      : (_isCannon ? 'buildings/archery.png' : 'buildings/tower.png');

  bool get canUpgrade => level < maxLevel;
  int get upgradeCost => (type.cost * 0.8 * level).round();
  int get sellValue => (invested * 0.7).round();

  double get range => _baseRange * (1 + 0.1 * (level - 1));
  double get damage => type.damage * (1 + 0.5 * (level - 1));
  double get fireRate => type.fireRate * (1 - 0.12 * (level - 1));

  void upgrade() {
    if (!canUpgrade) return;
    invested += upgradeCost; // must be added before the level changes
    level++;
    game.add(Burst(
      origin: position.clone(),
      count: 16,
      color: const Color(0xFFFFD54F),
      accent: const Color(0xFFFFFFFF),
      speed: 130,
      life: 0.6,
      size: 4,
      gravity: -60,
    ));
    game.add(FloatingText(
        'Level $level', position + Vector2(0, -size.y), const Color(0xFFFFE082)));
  }

  @override
  Future<void> onLoad() async {
    size = Vector2.all(game.gameMap.pathWidth * 0.9);
    _baseRange = game.size.y * type.rangeFactor;
    _sprite = await game.loadSprite(_spritePath);
    game.add(Burst(
      origin: position.clone(),
      count: 10,
      color: const Color(0xFFBCAAA4),
      speed: 90,
      life: 0.45,
      size: 5,
    ));
  }

  double _easeOutBack(double x) {
    const c1 = 1.70158;
    const c3 = c1 + 1;
    return (1 + c3 * pow(x - 1, 3) + c1 * pow(x - 1, 2)).toDouble();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    if (_showRange > 0) _showRange -= dt;
    if (_kick > 0) _kick = max(0.0, _kick - dt * 5);

    if (_buildAnim < 1) {
      _buildAnim = min(1.0, _buildAnim + dt / 0.35);
      final s = _easeOutBack(_buildAnim);
      scale.setValues(s, s);
    }

    _cooldown -= dt;
    final target = _findTarget();
    if (target != null) {
      _aim = atan2(
          target.position.y - position.y, target.position.x - position.x);
      if (_cooldown <= 0) {
        _fire(target);
        _cooldown = fireRate;
      }
    }
  }

  void _fire(Enemy target) {
    _kick = 1;
    final dir = Vector2(cos(_aim), sin(_aim));
    // shots leave from the top of the building
    final muzzle = position + Vector2(0, -size.y * 0.6) + dir * (size.x * 0.3);
    playSfx(_isFire
        ? 'fire'
        : _isFrost
            ? 'frost'
            : _isCannon
                ? 'cannon'
                : _isGun
                    ? 'gun'
                    : 'arrow');

    game.add(Projectile(
      start: muzzle.clone(),
      target: target,
      damage: damage,
      splashRadius: type.splashFactor * game.gameMap.pathWidth,
      slowAmount: type.slowFactor,
      slowSeconds: type.slowSeconds,
      burnDps: type.burnDps,
      burnSeconds: type.burnSeconds,
      isBullet: _isGun,
    ));

    if (_isCannon || _isFire || _isGun) {
      game.add(Burst(
        origin: muzzle,
        count: _isGun ? 3 : 7,
        color: const Color(0xFFFF9800),
        accent: const Color(0xFFFFEB3B),
        speed: 130,
        life: 0.25,
        size: _isGun ? 2.5 : 4,
      ));
    } else if (_isFrost) {
      game.add(Burst(
        origin: muzzle,
        count: 5,
        color: const Color(0xFF81D4FA),
        accent: const Color(0xFFFFFFFF),
        speed: 90,
        life: 0.3,
        size: 3,
      ));
    }
  }

  Enemy? _findTarget() {
    Enemy? best;
    double bestDistance = range;
    for (final enemy in game.children.whereType<Enemy>()) {
      if (enemy.isDead) continue;
      final d = position.distanceTo(enemy.position);
      if (d <= bestDistance) {
        best = enemy;
        bestDistance = d;
      }
    }
    return best;
  }

  @override
  void render(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final c = Offset(w / 2, h / 2);

    if (selected || _showRange > 0) {
      canvas.drawCircle(c, range, Paint()..color = const Color(0x22FFFFFF));
      canvas.drawCircle(
          c,
          range,
          Paint()
            ..color = selected ? const Color(0xAAFFD54F) : const Color(0x66FFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }

    if (level >= 3) {
      canvas.drawCircle(Offset(w / 2, h * 0.7), w * 0.9,
          Paint()..color = const Color(0x33FFD54F));
    }

    // Coloured aura so the tower types are easy to tell apart
    if (_isFrost || _isFire || _isGun) {
      final alpha = (50 + 30 * sin(_t * 3) + 30 * _kick).round();
      final color = _isFrost
          ? Color.fromARGB(alpha, 0, 176, 255)
          : (_isFire
              ? Color.fromARGB(alpha, 255, 109, 0)
              : Color.fromARGB(alpha, 33, 33, 33));
      canvas.drawCircle(
          Offset(w / 2, h * 0.45), w * 0.75, Paint()..color = color);
    }

    final base = Rect.fromCenter(
        center: Offset(w / 2, h * 0.92), width: w * 1.3, height: h * 0.3);
    canvas.drawOval(base, Paint()..color = const Color(0x44000000));

    canvas.save();
    canvas.translate(w / 2, h * 0.95);
    canvas.scale(1 + 0.05 * _kick, 1 - 0.09 * _kick);
    canvas.translate(-w / 2, -h * 0.95);
    final sprite = _sprite;
    if (sprite != null) {
      drawSpriteCentered(canvas, sprite, Vector2(w / 2, h * 0.45), h * 2.2);
    }
    if (level >= 2) {
      canvas.drawOval(
          base,
          Paint()
            ..color = level >= 3 ? const Color(0xFFFF6F00) : const Color(0xFFFFB300)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3);
    }
    canvas.restore();

    for (var i = 0; i < level; i++) {
      final pip = Offset(w / 2 + (i - (level - 1) / 2) * 12, h + 8);
      canvas.drawCircle(pip, 4.5, Paint()..color = const Color(0xFFFFD54F));
      canvas.drawCircle(
          pip,
          4.5,
          Paint()
            ..color = const Color(0xFF5D4037)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
    }
  }
}