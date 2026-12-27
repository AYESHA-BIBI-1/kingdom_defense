import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:flutter/material.dart' show TextStyle, FontWeight, Shadow;

class _Particle {
  _Particle({
    required this.pos,
    required this.vel,
    required double lifetime,
    required this.size,
    required this.color,
    required this.gravity,
  })  : life = lifetime,
        maxLife = lifetime;

  final Vector2 pos;
  final Vector2 vel;
  double life;
  final double maxLife;
  final double size;
  final Color color;
  final double gravity;
}

// A short burst of coloured dots (sparks, smoke, dust, snow)
class Burst extends Component {
  Burst({
    required Vector2 origin,
    required int count,
    required Color color,
    Color? accent,
    double speed = 140,
    double life = 0.5,
    double size = 4,
    double gravity = 0,
  }) : super(priority: 20) {
    final rng = Random();
    for (var i = 0; i < count; i++) {
      final angle = rng.nextDouble() * pi * 2;
      final v = speed * (0.35 + rng.nextDouble() * 0.65);
      _particles.add(
        _Particle(
          pos: origin.clone(),
          vel: Vector2(cos(angle) * v, sin(angle) * v),
          lifetime: life * (0.6 + rng.nextDouble() * 0.4),
          size: size * (0.6 + rng.nextDouble() * 0.7),
          color: (accent != null && i.isOdd) ? accent : color,
          gravity: gravity,
        ),
      );
    }
  }

  final List<_Particle> _particles = [];

  @override
  void update(double dt) {
    super.update(dt);
    for (final p in _particles) {
      p.life -= dt;
      p.vel.y += p.gravity * dt;
      p.pos.add(p.vel * dt);
    }
    _particles.removeWhere((p) => p.life <= 0);
    if (_particles.isEmpty) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint();
    for (final p in _particles) {
      final f = (p.life / p.maxLife).clamp(0.0, 1.0).toDouble();
      paint.color = p.color.withAlpha((f * 255).round());
      canvas.drawCircle(
        Offset(p.pos.x, p.pos.y),
        p.size * (0.4 + 0.6 * f),
        paint,
      );
    }
  }
}

// Text that floats upwards and fades away ("+15", "Level 2", "-1")
class FloatingText extends Component {
  FloatingText(
    this.text,
    this.pos,
    this.color, {
    this.fontSize = 22,
  }) : super(priority: 30);

  final String text;
  final Vector2 pos;
  final Color color;
  final double fontSize;

  static const double duration = 0.9;
  double _t = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    pos.y -= 45 * dt;
    if (_t >= duration) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final f = (1 - _t / duration).clamp(0.0, 1.0).toDouble();
    final alpha = (f * 255).round();
    final paint = TextPaint(
      style: TextStyle(
        color: color.withAlpha(alpha),
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        shadows: [Shadow(color: Color.fromARGB(alpha, 0, 0, 0), blurRadius: 4)],
      ),
    );
    paint.render(canvas, text, pos, anchor: Anchor.center);
  }
}