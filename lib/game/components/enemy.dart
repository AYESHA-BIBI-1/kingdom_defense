import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import '../kingdom_game.dart';
import '../sfx.dart';
import '../sprites.dart';
import 'effects.dart';
import 'enemy_type.dart';
import 'game_map.dart';

class Enemy extends PositionComponent with HasGameReference<KingdomGame> {
  Enemy(this.gameMap, this.type) : super(anchor: Anchor.center) {
    health = -1;
  }

  final GameMap gameMap;
  final EnemyType type;
  late double health;
  int _target = 1;
  bool _dead = false;
  double _slowTimer = 0;
  double _slowAmount = 0;
  double _frozen = 0;
  int _iceHits = 0;
  double _burnTimer = 0;
  double _burnDps = 0;
  double blocked = 0; // set by a soldier that is holding this monster
  double _flash = 0;
  double _phase = 0;
  double _t = 0;
  Vector2 _dir = Vector2(1, 0);
  Image? _sheet; // optional sprite strip with square frames

  bool get isDead => _dead;
  double get maxHealth => type.health * game.mode.health;

  @override
  Future<void> onLoad() async {
    health = maxHealth;
    size = Vector2.all(gameMap.pathWidth * type.sizeFactor);
    position = gameMap.waypoints.first.clone();
    try {
      _sheet = await game.images.load('enemies/${type.name.toLowerCase()}.png');
    } catch (_) {
      _sheet = null; // no picture: draw the monster in code
    }
  }

  void applySlow(double amount, double seconds) {
    if (_dead) return;
    _slowAmount = amount;
    _slowTimer = seconds;
    _iceHits++;
    if (_iceHits >= 3) {
      _iceHits = 0;
      _frozen = 1.2; // every third ice hit freezes solid
    }
  }

  void applyBurn(double dps, double seconds) {
    if (_dead) return;
    _burnDps = dps;
    _burnTimer = seconds;
  }

  void takeDamage(double amount) {
    if (_dead) return;
    health -= amount;
    _flash = 0.12;
    if (health <= 0) _die();
  }

  void _die() {
    _dead = true;
    playSfx('death', volume: 0.35);
    game.gold += type.reward;
    game.kills++;
    game.add(Burst(
      origin: position.clone(),
      count: 14,
      color: type.bodyColor,
      accent: type.outlineColor,
      speed: 170,
      life: 0.55,
      size: 5,
      gravity: 220,
    ));
    game.add(FloatingText(
        '+${type.reward}', position.clone(), const Color(0xFFFFD54F)));
    removeFromParent();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_dead) return;
    if (_flash > 0) _flash -= dt;

    if (_burnTimer > 0) {
      _burnTimer -= dt;
      health -= _burnDps * dt;
      if (health <= 0) {
        _die();
        return;
      }
    }
    if (_slowTimer > 0) {
      _slowTimer -= dt;
      if (_slowTimer <= 0) _slowAmount = 0;
    }
    if (_frozen > 0) {
      _frozen -= dt;
      return; // frozen: no walking, no animation
    }
    _t += dt;
    if (blocked > 0) {
      blocked -= dt;
      return; // fighting a soldier
    }

    if (_target >= gameMap.waypoints.length) {
      _dead = true;
      game.loseLife(type.lifeDamage);
      game.add(FloatingText('-${type.lifeDamage}',
          position + Vector2(0, -size.y), const Color(0xFFFF5252),
          fontSize: 30));
      removeFromParent();
      return;
    }

    final point = gameMap.waypoints[_target];
    final toTarget = point - position;
    final speedNow = type.speed * game.mode.speed * (1 - _slowAmount);
    final step = speedNow * dt;
    _phase += dt * speedNow / (size.x * 0.35);
    if (toTarget.length > 0.001) _dir = toTarget.normalized();
    if (toTarget.length <= step) {
      position = point.clone();
      _target++;
    } else {
      position += _dir * step;
    }
  }

  void _oval(Canvas c, double x, double y, double w, double h, Color color) {
    final rect = Rect.fromCenter(center: Offset(x, y), width: w, height: h);
    c.drawOval(rect, Paint()..color = color);
    c.drawOval(
        rect,
        Paint()
          ..color = type.outlineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
  }

  void _shape(Canvas c, List<double> p, Color color) {
    final path = Path()..moveTo(p[0], p[1]);
    for (var i = 2; i < p.length; i += 2) {
      path.lineTo(p[i], p[i + 1]);
    }
    path.close();
    c.drawPath(path, Paint()..color = color);
    c.drawPath(
        path,
        Paint()
          ..color = type.outlineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
  }

  void _eye(Canvas c, double x, double y, double s) {
    c.drawCircle(Offset(x, y), s * 1.8, Paint()..color = const Color(0x55FF1744));
    c.drawCircle(Offset(x, y), s, Paint()..color = const Color(0xFFFFEA00));
    c.drawRect(Rect.fromCenter(center: Offset(x, y), width: s * 0.45, height: s * 1.6),
        Paint()..color = const Color(0xFF000000));
  }

  // Monsters are drawn facing right, with (0, 0) at their centre
  void _drawMonster(Canvas c, double r) {
    final skin = type.bodyColor;
    final dark = Color.lerp(skin, const Color(0xFF000000), 0.35)!;
    const bone = Color(0xFFF5F0DC);
    final step = sin(_phase) * r * 0.25;

    if (type.name == 'Wolf') {
      for (final x in [-0.7, -0.35, 0.3, 0.65]) {
        final s = (x == -0.7 || x == 0.3) ? step : -step;
        _shape(c, [r * x, r * 0.2, r * x + r * 0.25, r * 0.2, r * x + s, r], dark);
      }
      _shape(c, [-r * 0.7, -r * 0.1, -r * 1.5, -r * 0.6, -r * 0.8, r * 0.3], dark);
      _oval(c, -r * 0.1, r * 0.1, r * 1.8, r, skin);
      _shape(c, [-r * 0.6, -r * 0.3, -r * 0.3, -r * 0.75, 0, -r * 0.35, r * 0.2, -r * 0.8, r * 0.4, -r * 0.3], dark);
      _shape(c, [r * 0.45, -r * 0.5, r * 0.55, -r * 1.2, r * 0.9, -r * 0.7], dark);
      _oval(c, r * 0.8, -r * 0.35, r * 0.95, r * 0.85, skin);
      _shape(c, [r * 1.0, -r * 0.4, r * 1.65, -r * 0.1, r * 1.0, r * 0.15], skin);
      _shape(c, [r * 1.15, r * 0.05, r * 1.25, r * 0.35, r * 1.35, r * 0.02], bone);
      _eye(c, r * 0.95, -r * 0.45, r * 0.13);
    } else if (type.name == 'Bear') {
      for (final x in [-0.75, -0.3, 0.25, 0.7]) {
        final s = (x == -0.75 || x == 0.25) ? step : -step;
        _shape(c, [r * x - r * 0.15, r * 0.2, r * x + r * 0.2, r * 0.2,
          r * x + s + r * 0.2, r, r * x + s - r * 0.15, r], dark);
      }
      _oval(c, -r * 0.1, 0, r * 2.0, r * 1.4, skin);
      _oval(c, r * 0.65, -r * 0.95, r * 0.35, r * 0.35, dark);
      _oval(c, r * 1.15, -r * 0.95, r * 0.35, r * 0.35, dark);
      _oval(c, r * 0.85, -r * 0.5, r * 1.0, r * 0.95, skin);
      _oval(c, r * 1.25, -r * 0.3, r * 0.6, r * 0.45, const Color(0xFFD7A86E));
      _oval(c, r * 1.48, -r * 0.4, r * 0.22, r * 0.18, const Color(0xFF212121));
      _shape(c, [r * 1.15, -r * 0.14, r * 1.22, r * 0.12, r * 1.32, -r * 0.14], bone);
      _eye(c, r * 0.95, -r * 0.65, r * 0.11);
    } else if (type.name == 'Dragon') {
      final flap = sin(_t * 5) * r * 0.5;
      _shape(c, [-r * 0.2, -r * 0.2, -r * 1.5, -r * 1.3 + flap, -r * 1.1, -r * 0.4 + flap, -r * 1.3, r * 0.1, -r * 0.6, 0], dark);
      _shape(c, [-r * 0.6, r * 0.2, -r * 1.6, r * 0.6 + step, -r * 1.9, r * 0.2 + step, -r * 1.5, r * 0.9, -r * 0.4, r * 0.7], skin);
      _shape(c, [-r * 0.4, r * 0.5, -r * 0.5 + step, r * 1.1, -r * 0.1 + step, r * 1.1], dark);
      _shape(c, [r * 0.3, r * 0.5, r * 0.2 - step, r * 1.1, r * 0.6 - step, r * 1.1], dark);
      _oval(c, 0, r * 0.2, r * 1.6, r * 1.2, skin);
      _oval(c, r * 0.15, r * 0.4, r * 0.9, r * 0.65, const Color(0xFFFFB74D));
      _shape(c, [r * 0.3, -r * 0.2, r * 0.7, -r * 0.9, r * 1.1, -r * 0.7, r * 0.75, r * 0.2], skin);
      _shape(c, [r * 0.8, -r * 1.1, r * 0.4, -r * 1.6, r * 1.05, -r * 1.25], bone);
      _oval(c, r * 1.05, -r * 0.9, r * 0.8, r * 0.6, skin);
      _shape(c, [r * 1.2, -r * 1.05, r * 1.8, -r * 0.8, r * 1.2, -r * 0.65], skin);
      _eye(c, r * 1.15, -r * 0.98, r * 0.12);
      _shape(c, [r * 0.2, -r * 0.1, -r * 0.5, -r * 1.6 + flap, -r * 0.1, -r * 0.9 + flap, -r * 0.9, -r * 0.8 + flap, -r * 0.3, r * 0.1], dark);
    } else {
      final orc = type.name == 'Orc';
      _shape(c, [-r * 0.45, r * 0.4, -r * 0.5 + step, r, -r * 0.1 + step, r], dark);
      _shape(c, [r * 0.1, r * 0.4, r * 0.1 - step, r, r * 0.5 - step, r], dark);
      _oval(c, 0, r * 0.15, r * (orc ? 1.5 : 1.0), r * 1.0, orc ? const Color(0xFF5D4037) : dark);
      if (orc) {
        _shape(c, [-r * 0.8, -r * 0.3, -r * 0.65, -r * 0.85, -r * 0.35, -r * 0.35], const Color(0xFF90A4AE));
      }
      _oval(c, r * 0.1, -r * 0.5, r * 1.1, r * 0.95, skin);
      if (orc) {
        _shape(c, [-r * 0.2, -r * 0.85, -r * 0.55, -r * 1.45, r * 0.1, -r * 0.95], bone);
        _shape(c, [r * 0.4, -r * 0.9, r * 0.85, -r * 1.45, r * 0.6, -r * 0.75], bone);
      } else {
        _shape(c, [-r * 0.35, -r * 0.6, -r * 1.3, -r * 1.0, -r * 0.3, -r * 0.3], skin);
        _shape(c, [r * 0.5, -r * 0.7, r * 1.2, -r * 1.2, r * 0.65, -r * 0.4], skin);
      }
      _eye(c, r * 0.15, -r * 0.6, r * 0.12);
      _eye(c, r * 0.5, -r * 0.6, r * 0.12);
      _oval(c, r * 0.35, -r * 0.22, r * 0.55, r * 0.25, const Color(0xFF3E1A1A));
      _shape(c, [r * 0.15, -r * 0.15, r * 0.2, -r * 0.5, r * 0.3, -r * 0.18], bone);
      _shape(c, [r * 0.45, -r * 0.18, r * 0.55, -r * 0.5, r * 0.6, -r * 0.15], bone);
      // Weapon swings faster while fighting
      c.save();
      c.translate(r * 0.6, r * 0.2);
      c.rotate(blocked > 0 ? sin(_t * 12) * 0.9 : sin(_phase) * 0.2);
      _shape(c, [-r * 0.08, r * 0.1, r * 0.4, -r * 0.8, r * 0.55, -r * 0.7, r * 0.08, r * 0.15], const Color(0xFF6D4C41));
      _oval(c, r * 0.52, -r * 0.82, r * 0.45, r * 0.5, orc ? const Color(0xFF90A4AE) : const Color(0xFF8D6E63));
      c.restore();
      _oval(c, r * 0.6, r * 0.2, r * 0.35, r * 0.35, skin);
    }
  }

  @override
  void render(Canvas canvas) {
    final r = size.x / 2;
    canvas.drawOval(
        Rect.fromCenter(center: Offset(r, r * 2), width: r * 1.8, height: r * 0.45),
        Paint()..color = const Color(0x55000000));

    canvas.save();
    canvas.translate(r, r - sin(_phase).abs() * r * 0.1);
    if (_dir.x < -0.1) canvas.scale(-1, 1);
    final sheet = _sheet;
    if (sheet != null) {
      final side = sheet.height.toDouble();
      final frames = sheet.width ~/ sheet.height;
      final i = (_t * 10).floor() % max(1, frames);
      Sprite(sheet, srcPosition: Vector2(i * side, 0), srcSize: Vector2.all(side))
          .render(canvas,
              size: size * (2.8 * side / 192), anchor: Anchor.center, overridePaint: pixelPaint);
    } else {
      _drawMonster(canvas, r);
    }
    if (_flash > 0) {
      canvas.drawCircle(Offset.zero, r * 0.9, Paint()..color = const Color(0x77FFFFFF));
    }
    canvas.restore();

    if (_burnTimer > 0) {
      drawFire(canvas, r, r * 1.9, r * 2.6, _t);
      drawFire(canvas, r * 0.4, r * 1.8, r * 1.5, _t + 0.3);
      drawFire(canvas, r * 1.6, r * 1.8, r * 1.5, _t + 0.6);
    }
    if (_frozen > 0) {
      final ice = Path()
        ..moveTo(-r * 0.2, r * 1.9)
        ..lineTo(0, r * 0.2)
        ..lineTo(r * 0.8, -r * 0.3)
        ..lineTo(r * 1.9, r * 0.3)
        ..lineTo(r * 2.2, r * 1.9)
        ..close();
      canvas.drawPath(ice, Paint()..color = const Color(0x8881D4FA));
      canvas.drawPath(
          ice,
          Paint()
            ..color = const Color(0xFFE1F5FE)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
      drawCrystal(canvas, 0, r * 2, r * 0.6, r * 1.3);
      drawCrystal(canvas, r * 2, r * 2, r * 0.7, r * 1.6);
      drawCrystal(canvas, r, r * 2.1, r * 0.5, r * 0.8);
    } else if (_slowTimer > 0) {
      canvas.drawCircle(Offset(r, r), r, Paint()..color = const Color(0x4400B0FF));
    }

    final frac = (health / maxHealth).clamp(0.0, 1.0).toDouble();
    final top = -r * 0.8;
    canvas.drawRect(Rect.fromLTWH(0, top, size.x, 7), Paint()..color = const Color(0xCC000000));
    canvas.drawRect(Rect.fromLTWH(1, top + 1, (size.x - 2) * frac, 5),
        Paint()..color = Color(frac > 0.5 ? 0xFF39D353 : (frac > 0.25 ? 0xFFFFC107 : 0xFFFF5252)));
  }
}