import 'dart:ui';
import 'package:flame/components.dart';
import '../kingdom_game.dart';
import 'effects.dart';

class Explosion extends PositionComponent with HasGameReference<KingdomGame> {
  Explosion(Vector2 pos, this.maxRadius)
      : super(position: pos, anchor: Anchor.center);

  final double maxRadius;
  static const double duration = 0.35;
  double _t = 0;

  @override
  Future<void> onLoad() async {
    // Flying sparks and rising smoke
    game.add(
      Burst(
        origin: position.clone(),
        count: 16,
        color: const Color(0xFFFF9800),
        accent: const Color(0xFFFFEB3B),
        speed: maxRadius * 3.2,
        life: 0.55,
        size: 5,
        gravity: 120,
      ),
    );
    game.add(
      Burst(
        origin: position.clone(),
        count: 8,
        color: const Color(0xFF616161),
        speed: maxRadius * 1.2,
        life: 0.8,
        size: 7,
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    if (_t >= duration) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final progress = (_t / duration).clamp(0.0, 1.0).toDouble();
    final eased = 1 - (1 - progress) * (1 - progress);
    final fade = 1 - progress;

    // Orange fireball, bright core, and a white shockwave ring
    canvas.drawCircle(
      Offset.zero,
      maxRadius * (0.4 + 0.6 * eased),
      Paint()..color = Color.fromARGB((fade * 190).round(), 255, 120, 0),
    );
    canvas.drawCircle(
      Offset.zero,
      maxRadius * 0.6 * eased,
      Paint()..color = Color.fromARGB((fade * 230).round(), 255, 235, 120),
    );
    canvas.drawCircle(
      Offset.zero,
      maxRadius * (0.5 + 0.7 * eased),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = Color.fromARGB((fade * 220).round(), 255, 255, 255),
    );
  }
}