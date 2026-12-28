import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

// One impact: glow flash, shockwave, flying sparks and rising smoke
class Fx extends PositionComponent {
  Fx(Vector2 at, this.color, this.radius, {this.smoke = true})
      : super(position: at.clone(), priority: 20);

  final Color color;
  final double radius;
  final bool smoke;
  final Random _r = Random();
  late final List<double> _angles =
      List.generate(14, (_) => _r.nextDouble() * 2 * pi);
  double _t = 0;

  @override
  void update(double dt) {
    _t += dt;
    if (_t > 0.7) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final p = (_t / 0.7).clamp(0.0, 1.0);
    final out = 1 - pow(1 - p, 3).toDouble();
    if (smoke) {
      for (var i = 0; i < 6; i++) {
        final a = _angles[i];
        canvas.drawCircle(
            Offset(cos(a), sin(a) * 0.5) * (radius * out * 0.7) +
                Offset(0, -radius * p),
            radius * (0.2 + 0.3 * p),
            Paint()
              ..color = Color.fromRGBO(50, 45, 40, 0.45 * (1 - p))
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      }
    }
    final light = Paint()
      ..blendMode = BlendMode.plus
      ..color = color.withValues(alpha: 1 - p)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawCircle(Offset.zero, radius * 0.7 * (1 - p), light);
    canvas.drawCircle(
        Offset.zero,
        radius * out,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * (1 - p)
          ..color = color.withValues(alpha: 1 - p));
    final spark = Paint()
      ..blendMode = BlendMode.plus
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 1 - p);
    for (final a in _angles) {
      final d = Offset(cos(a), sin(a));
      final fall = Offset(0, radius * p * p);
      canvas.drawLine(d * (radius * out * 1.1) + fall,
          d * (radius * out * 1.4) + fall, spark);
    }
  }
}