import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import '../kingdom_game.dart';
import '../sfx.dart';
import '../sprites.dart';
import 'effects.dart';
import 'enemy.dart';

// A shield soldier who stands on the road and holds back up to two monsters
class Soldier extends PositionComponent with HasGameReference<KingdomGame> {
  Soldier(Vector2 pos) : super(position: pos, anchor: Anchor.center);

  static const double maxHealth = 150;
  double health = maxHealth;
  double _attack = 0;
  double _t = 0;
  bool _fighting = false;
  Image? _idle;
  Image? _swing;

  @override
  Future<void> onLoad() async {
    size = Vector2.all(game.gameMap.pathWidth * 0.6);
    try {
      _idle = await game.images.load('allies/idle.png');
      _swing = await game.images.load('allies/attack.png');
    } catch (_) {
      // missing pictures: the soldier is drawn in code
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (dt == 0) return;
    _t += dt;
    _attack -= dt;

    final foes = game.children
        .whereType<Enemy>()
        .where((e) =>
            !e.isDead &&
            e.type.name != 'Dragon' && // dragons fly past
            e.position.distanceTo(position) < game.gameMap.pathWidth * 0.8)
        .take(2)
        .toList();
    _fighting = foes.isNotEmpty;

    for (final foe in foes) {
      foe.blocked = 0.1;
      health -= foe.type.lifeDamage * 12 * 0.5 * dt; // the shield halves damage
    }
    if (_fighting && _attack <= 0) {
      foes.first.takeDamage(22);
      playSfx('sword');
      _attack = 0.7;
    }
    if (health <= 0) {
      game.add(Burst(
          origin: position.clone(),
          count: 10,
          color: const Color(0xFF90A4AE),
          speed: 120,
          life: 0.4,
          size: 4));
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final s = size.x;
    final sheet = _fighting ? _swing : _idle;
    if (sheet != null) {
      final side = sheet.height.toDouble();
      final i = (_t * 10).floor() % max(1, sheet.width ~/ sheet.height);
      Sprite(sheet, srcPosition: Vector2(i * side, 0), srcSize: Vector2.all(side))
          .render(canvas,
              position: size / 2,
              size: size * 3,
              anchor: Anchor.center,
              overridePaint: pixelPaint);
      _drawHealth(canvas, s);
      return;
    }
    final steel = Paint()..color = const Color(0xFFB0BEC5);
    final blue = Paint()..color = const Color(0xFF1E63B5);
    final gold = Paint()..color = const Color(0xFFFFD54F);

    canvas.drawOval(Rect.fromLTWH(s * 0.1, s * 0.85, s * 0.8, s * 0.2),
        Paint()..color = const Color(0x55000000));
    canvas.drawRect(Rect.fromLTWH(s * 0.32, s * 0.7, s * 0.12, s * 0.25), steel);
    canvas.drawRect(Rect.fromLTWH(s * 0.56, s * 0.7, s * 0.12, s * 0.25), steel);
    canvas.drawRect(Rect.fromLTWH(s * 0.28, s * 0.4, s * 0.44, s * 0.34), blue);
    canvas.drawCircle(Offset(s * 0.5, s * 0.27), s * 0.17, steel);
    canvas.drawRect(Rect.fromLTWH(s * 0.4, s * 0.25, s * 0.24, s * 0.05),
        Paint()..color = const Color(0xFF212121));

    canvas.save();
    canvas.translate(s * 0.72, s * 0.55);
    canvas.rotate(_fighting ? sin(_t * 12) * 0.8 : 0.3);
    canvas.drawRect(Rect.fromLTWH(-2, -s * 0.5, 4, s * 0.5), steel);
    canvas.drawRect(Rect.fromLTWH(-6, -4, 12, 4), gold);
    canvas.restore();

    // Shield
    final shield = Path()
      ..moveTo(s * 0.08, s * 0.4)
      ..lineTo(s * 0.45, s * 0.4)
      ..lineTo(s * 0.42, s * 0.68)
      ..lineTo(s * 0.265, s * 0.85)
      ..lineTo(s * 0.11, s * 0.68)
      ..close();
    canvas.drawPath(shield, blue);
    canvas.drawPath(
        shield,
        Paint()
          ..color = const Color(0xFFFFD54F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
    canvas.drawCircle(Offset(s * 0.265, s * 0.58), s * 0.05, gold);

    _drawHealth(canvas, s);
  }

  void _drawHealth(Canvas canvas, double s) {
    canvas.drawRect(Rect.fromLTWH(0, 0, s, 5), Paint()..color = const Color(0xCC000000));
    canvas.drawRect(Rect.fromLTWH(0, 0, s * max(0, health) / maxHealth, 5),
        Paint()..color = const Color(0xFF39D353));
  }
}