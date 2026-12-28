import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import '../kingdom_game.dart';
import '../sfx.dart';
import '../sprites.dart';
import 'effects.dart';
import 'enemy.dart';
import 'explosion.dart';
import 'fx.dart';

class Projectile extends PositionComponent with HasGameReference<KingdomGame> {
  Projectile({
    required Vector2 start,
    required this.target,
    required this.damage,
    this.splashRadius = 0,
    this.slowAmount = 0,
    this.slowSeconds = 0,
    this.burnDps = 0,
    this.burnSeconds = 0,
    this.isBullet = false,
  }) : super(position: start, size: Vector2(20, 6), anchor: Anchor.center) {
    _startDistance = max(1.0, start.distanceTo(target.position));
  }

  final Enemy target;
  final double damage;
  final double splashRadius;
  final double slowAmount;
  final double slowSeconds;
  final double burnDps;
  final double burnSeconds;
  final bool isBullet;

  double _startDistance = 1;
  double _lift = 0;
  double _t = 0;

  bool get isCannonball => splashRadius > 0;
  bool get isFrost => slowAmount > 0;
  bool get isFire => burnDps > 0;
  double get speed => isBullet
      ? 950
      : (isCannonball ? 300 : (isFire ? 420 : (isFrost ? 380 : 750)));

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    if (target.isDead || target.isRemoving || target.isRemoved) {
      removeFromParent();
      return;
    }
    final toTarget = target.position - position;
    final step = speed * dt;
    if (isCannonball) {
      final progress =
          (1 - toTarget.length / _startDistance).clamp(0.0, 1.0).toDouble();
      _lift = sin(pi * progress) * min(70.0, _startDistance * 0.35);
    }
    if (toTarget.length <= step + target.size.x / 2) {
      _hit();
    } else {
      position += toTarget.normalized() * step;
      if (!isCannonball) angle = atan2(toTarget.y, toTarget.x);
    }
  }

  void _hit() {
    game.add(Fx(
        target.position,
        Color(isFrost
            ? 0xFF80D8FF
            : (isFire || isCannonball ? 0xFFFF6D00 : 0xFFFFF59D)),
        isCannonball ? splashRadius : (isFire ? 48 : (isFrost ? 40 : 18)),
        smoke: isFire || isCannonball));
    if (isCannonball) {
      final impact = target.position.clone();
      for (final e in game.children.whereType<Enemy>().toList()) {
        if (e.position.distanceTo(impact) <= splashRadius) e.takeDamage(damage);
      }
      game.add(Explosion(impact, splashRadius));
      playSfx('explosion');
    } else {
      if (isFrost) target.applySlow(slowAmount, slowSeconds);
      if (isFire) target.applyBurn(burnDps, burnSeconds);
      target.takeDamage(damage);
      if (isFrost || isFire) {
        game.add(Burst(
          origin: target.position.clone(),
          count: 8,
          color: Color(isFire ? 0xFFFF6D00 : 0xFF81D4FA),
          accent: Color(isFire ? 0xFFFFD600 : 0xFFFFFFFF),
          speed: 100,
          life: 0.4,
          size: 3,
        ));
      }
    }
    removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    const mid = Offset(10, 3);
    if (isCannonball) {
      canvas.drawCircle(mid.translate(0, -_lift), 7, Paint()..color = const Color(0xFF212121));
    } else if (isFire) {
      // A flame stream: it grows out of the tower, with the hot head in front
      final travelled = max(0.0, _t * speed);
      final length = min(80.0, travelled);
      for (var i = 12; i >= 0; i--) {
        final f = i / 12; // 0 = head, 1 = end of the tail
        final wobble = sin(_t * 30 - i * 0.9) * 4 * f;
        final color = f < 0.25
            ? const Color(0xFFFFF59D)
            : (f < 0.6 ? const Color(0xDDFF9800) : const Color(0x88F4511E));
        canvas.drawCircle(
            mid.translate(-length * f, wobble),
            13 * (1 - f) + 3,
            Paint()
              ..color = color
              ..blendMode = BlendMode.plus
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      }
    } else if (isFrost) {
      canvas.save();
      canvas.translate(10, 3);
      canvas.rotate(pi / 2);
      drawCrystal(canvas, 0, 12, 11, 26);
      canvas.restore();
    } else if (isBullet) {
      canvas.drawRect(const Rect.fromLTWH(4, 1, 12, 4), Paint()..color = const Color(0xFFFFEE58));
    } else {
      canvas.drawRect(const Rect.fromLTWH(0, 2, 15, 2), Paint()..color = const Color(0xFF6B4423));
      canvas.drawPath(
          Path()
            ..moveTo(14, 0)
            ..lineTo(20, 3)
            ..lineTo(14, 6)
            ..close(),
          Paint()..color = const Color(0xFFE0E0E0));
    }
  }
}