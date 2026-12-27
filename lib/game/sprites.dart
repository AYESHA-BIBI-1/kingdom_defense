import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/sprite.dart';

final Paint pixelPaint = Paint()..filterQuality = FilterQuality.none;

// Fire animation strip, loaded by the game
Image? fireSheet;

void drawSpriteCentered(
    Canvas canvas, Sprite sprite, Vector2 center, double height) {
  final ratio = sprite.srcSize.x / sprite.srcSize.y;
  sprite.render(canvas,
      position: center,
      size: Vector2(height * ratio, height),
      anchor: Anchor.center,
      overridePaint: pixelPaint);
}

// Animated fire whose bottom sits at (x, y)
void drawFire(Canvas canvas, double x, double y, double height, double t) {
  final sheet = fireSheet;
  if (sheet == null) {
    for (var i = 0; i < 3; i++) {
      final h = height * (0.7 + 0.3 * sin(t * 14 + i * 2));
      final cx = x + (i - 1) * height * 0.22;
      canvas.drawPath(
          Path()
            ..moveTo(cx - height * 0.18, y)
            ..quadraticBezierTo(cx - height * 0.2, y - h * 0.5, cx, y - h)
            ..quadraticBezierTo(
                cx + height * 0.2, y - h * 0.5, cx + height * 0.18, y)
            ..close(),
          Paint()..color = Color(i == 1 ? 0xEEFFD600 : 0xDDFF6D00));
    }
    return;
  }
  final side = sheet.height.toDouble();
  final i = (t * 12).floor() % max(1, sheet.width ~/ sheet.height);
  Sprite(sheet, srcPosition: Vector2(i * side, 0), srcSize: Vector2.all(side))
      .render(canvas,
          position: Vector2(x, y),
          size: Vector2.all(height),
          anchor: Anchor.bottomCenter,
          overridePaint: pixelPaint);
}

// A sharp ice crystal standing on (x, y)
void drawCrystal(Canvas canvas, double x, double y, double w, double h) {
  final left = Path()
    ..moveTo(x - w / 2, y)
    ..lineTo(x - w * 0.35, y - h * 0.65)
    ..lineTo(x, y - h)
    ..lineTo(x, y)
    ..close();
  final right = Path()
    ..moveTo(x, y)
    ..lineTo(x, y - h)
    ..lineTo(x + w * 0.35, y - h * 0.65)
    ..lineTo(x + w / 2, y)
    ..close();
  canvas.drawPath(left, Paint()..color = const Color(0xDDE1F5FE));
  canvas.drawPath(right, Paint()..color = const Color(0xCC4FC3F7));
}