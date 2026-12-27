import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import 'maps.dart';

class _Decor {
  _Decor(this.kind, this.pos, this.scale, this.phase);
  final int kind; // 0 tree or cactus, 1 bush, 2 rock, 3 flowers or dune, 4 tuft
  final Vector2 pos;
  final double scale;
  final double phase; // makes every plant sway at a different moment
}

class _Pebble {
  _Pebble(this.pos, this.radius);
  final Vector2 pos;
  final double radius;
}

class GameMap extends Component {
  MapInfo info = allMaps[0];
  List<Vector2> waypoints = [];
  Vector2 _size = Vector2.zero();
  double pathWidth = 50;
  double _t = 0; // running time, used for swaying and drifting clouds
  final List<_Decor> _decor = [];
  final List<_Pebble> _pebbles = [];

  bool get _desert => info.name == 'Desert Canyon';

  // Switch to another map (called when the player picks one)
  void setMap(MapInfo newInfo) {
    info = newInfo;
    _rebuild();
  }

  void _rebuild() {
    if (_size.x == 0) return;
    pathWidth = _size.y * 0.09;
    waypoints = info.points
        .map((p) => Vector2(p.dx * _size.x, p.dy * _size.y))
        .toList();
    _buildScenery();
  }

  void _buildScenery() {
    _decor.clear();
    _pebbles.clear();
    final rng = Random(info.name.length * 977 + 13);
    final u = pathWidth;

    // Pebbles scattered along the road
    for (var i = 0; i < waypoints.length - 1; i++) {
      final a = waypoints[i];
      final ab = waypoints[i + 1] - a;
      final length = ab.length;
      if (length == 0) continue;
      final perp = Vector2(-ab.y, ab.x)..normalize();
      final count = (length / 22).floor();
      for (var k = 0; k < count; k++) {
        final offset = (rng.nextDouble() * 2 - 1) * u * 0.38;
        final p = a + (ab * rng.nextDouble()) + (perp * offset);
        _pebbles.add(_Pebble(p, 1.5 + rng.nextDouble() * 2.5));
      }
    }

    // Trees, bushes, rocks and flowers (never on the road or the build bar)
    var tries = 0;
    while (_decor.length < 46 && tries < 900) {
      tries++;
      final p = Vector2(rng.nextDouble() * _size.x, rng.nextDouble() * _size.y);
      if (p.y > _size.y - 100) continue;
      if (isOnRoad(p, margin: u * 0.55)) continue;
      if (_decor.any((d) => d.pos.distanceTo(p) < u * 1.1)) continue;
      final roll = rng.nextDouble();
      final kind = roll < 0.30 ? 0 : (roll < 0.50 ? 1 : (roll < 0.68 ? 2 : 3));
      _decor.add(
        _Decor(kind, p, 0.8 + rng.nextDouble() * 0.5, rng.nextDouble() * 6.28),
      );
    }

    // Many small grass tufts
    for (var i = 0; i < 60; i++) {
      final p = Vector2(rng.nextDouble() * _size.x, rng.nextDouble() * _size.y);
      if (isOnRoad(p, margin: 8)) continue;
      _decor.add(
        _Decor(4, p, 0.8 + rng.nextDouble() * 0.6, rng.nextDouble() * 6.28),
      );
    }

    // Draw from top to bottom, so lower objects overlap higher ones
    _decor.sort((a, b) => a.pos.y.compareTo(b.pos.y));
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _size = size.clone();
    _rebuild();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
  }

  @override
  void render(Canvas canvas) {
    if (waypoints.isEmpty) return;

    // Light stripes on the ground
    final stripe = Paint()..color = const Color(0x1AFFFFFF);
    for (double x = 0; x < _size.x; x += 120) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 60, _size.y), stripe);
    }

    // Build the road as one connected line
    final road = Path()..moveTo(waypoints.first.x, waypoints.first.y);
    for (final p in waypoints.skip(1)) {
      road.lineTo(p.x, p.y);
    }

    final border = Paint()
      ..color = info.roadBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = pathWidth + 12
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final dirt = Paint()
      ..color = info.roadFill
      ..style = PaintingStyle.stroke
      ..strokeWidth = pathWidth
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final light = Paint()
      ..color = Color.lerp(info.roadFill, const Color(0xFFFFFFFF), 0.22)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = pathWidth * 0.55
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(road, border);
    canvas.drawPath(road, dirt);
    canvas.drawPath(road, light);

    // Pebbles on the road
    final pebblePaint = Paint()..color = info.roadBorder.withAlpha(110);
    for (final p in _pebbles) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(p.pos.x, p.pos.y),
          width: p.radius * 2.4,
          height: p.radius * 1.6,
        ),
        pebblePaint,
      );
    }

    // Scenery
    for (final d in _decor) {
      _drawDecor(canvas, d);
    }

    // Soft shadows of clouds drifting over the ground
    _drawClouds(canvas);
  }

  void _drawClouds(Canvas canvas) {
    final span = _size.x + 500;
    for (var i = 0; i < 3; i++) {
      final speed = 14.0 + i * 6;
      final x = ((_t * speed + i * span / 3) % span) - 250;
      final y = _size.y * (0.22 + i * 0.28);
      for (var k = 0; k < 4; k++) {
        final s = 1 - k * 0.2;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 340 * s, height: 130 * s),
          Paint()..color = const Color(0x0C000000),
        );
      }
    }
  }

  void _drawDecor(Canvas canvas, _Decor d) {
    final u = pathWidth * d.scale;
    final x = d.pos.x;
    final y = d.pos.y;
    final sway = sin(_t * 1.6 + d.phase);
    final shadow = Paint()..color = const Color(0x2E000000);

    // Grass tuft (or a tiny stone in the desert)
    if (d.kind == 4) {
      final blade = Paint()
        ..color = _desert ? const Color(0x558D6E63) : const Color(0x552E7D32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      for (var i = -1; i <= 1; i++) {
        canvas.drawLine(
          Offset(x + i * 3.0, y),
          Offset(x + i * 5.0 + sway * 1.5, y - u * 0.22),
          blade,
        );
      }
      return;
    }

    if (!_desert) {
      if (d.kind == 0) {
        // Tree
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y + u * 0.05), width: u * 1.0, height: u * 0.32),
          shadow,
        );
        canvas.drawRect(
          Rect.fromLTWH(x - u * 0.09, y - u * 0.55, u * 0.18, u * 0.6),
          Paint()..color = const Color(0xFF6D4C41),
        );
        final sx = sway * 2;
        canvas.drawCircle(Offset(x + sx, y - u * 0.95), u * 0.5, Paint()..color = const Color(0xFF2E7D32));
        canvas.drawCircle(Offset(x - u * 0.3 + sx, y - u * 0.7), u * 0.38, Paint()..color = const Color(0xFF388E3C));
        canvas.drawCircle(Offset(x + u * 0.32 + sx, y - u * 0.72), u * 0.36, Paint()..color = const Color(0xFF388E3C));
        canvas.drawCircle(Offset(x - u * 0.1 + sx, y - u * 1.1), u * 0.22, Paint()..color = const Color(0xFF66BB6A));
      } else if (d.kind == 1) {
        // Bush
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y + u * 0.02), width: u * 0.9, height: u * 0.26),
          shadow,
        );
        final bush = Paint()..color = const Color(0xFF43A047);
        canvas.drawCircle(Offset(x - u * 0.22, y - u * 0.2), u * 0.28, bush);
        canvas.drawCircle(Offset(x + u * 0.2, y - u * 0.2), u * 0.28, bush);
        canvas.drawCircle(Offset(x, y - u * 0.35), u * 0.32, bush);
        canvas.drawCircle(Offset(x - u * 0.08, y - u * 0.42), u * 0.14, Paint()..color = const Color(0xFF81C784));
      } else if (d.kind == 2) {
        // Rock
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: u * 0.8, height: u * 0.22),
          shadow,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y - u * 0.15), width: u * 0.7, height: u * 0.45),
          Paint()..color = const Color(0xFF9E9E9E),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x - u * 0.1, y - u * 0.22), width: u * 0.3, height: u * 0.16),
          Paint()..color = const Color(0xFFCFCFCF),
        );
      } else {
        // Flowers
        const colors = [
          Color(0xFFFF5252),
          Color(0xFFFFEB3B),
          Color(0xFFFFFFFF),
          Color(0xFFE040FB),
        ];
        for (var i = 0; i < 5; i++) {
          final fx = x + cos(d.phase + i * 1.7) * u * 0.3;
          final fy = y + sin(d.phase * 2 + i) * u * 0.15;
          final top = Offset(fx + sway * 1.5, fy - u * 0.3);
          canvas.drawLine(
            Offset(fx, fy),
            top,
            Paint()
              ..color = const Color(0xFF2E7D32)
              ..strokeWidth = 2,
          );
          canvas.drawCircle(top, u * 0.09, Paint()..color = colors[i % 4]);
          canvas.drawCircle(top, u * 0.035, Paint()..color = const Color(0xFFFFA000));
        }
      }
      return;
    }

    // ----- Desert scenery -----
    if (d.kind == 0) {
      // Cactus
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y + u * 0.03), width: u * 0.8, height: u * 0.25),
        shadow,
      );
      final cactus = Paint()..color = const Color(0xFF2E8B57);
      final edge = Paint()
        ..color = const Color(0xFF1B5E20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      final parts = [
        RRect.fromRectAndRadius(Rect.fromLTWH(x - u * 0.12, y - u * 1.1, u * 0.24, u * 1.15), Radius.circular(u * 0.12)),
        RRect.fromRectAndRadius(Rect.fromLTWH(x - u * 0.34, y - u * 0.55, u * 0.34, u * 0.13), Radius.circular(u * 0.06)),
        RRect.fromRectAndRadius(Rect.fromLTWH(x - u * 0.34, y - u * 0.8, u * 0.13, u * 0.38), Radius.circular(u * 0.06)),
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y - u * 0.45, u * 0.34, u * 0.13), Radius.circular(u * 0.06)),
        RRect.fromRectAndRadius(Rect.fromLTWH(x + u * 0.21, y - u * 0.7, u * 0.13, u * 0.38), Radius.circular(u * 0.06)),
      ];
      for (final part in parts) {
        canvas.drawRRect(part, cactus);
        canvas.drawRRect(part, edge);
      }
    } else if (d.kind == 1) {
      // Dry bush
      final twig = Paint()
        ..color = const Color(0xFF8D6E63)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 7; i++) {
        final a = -pi / 2 + (i - 3) * 0.35 + sway * 0.04;
        canvas.drawLine(
          Offset(x, y),
          Offset(x + cos(a) * u * 0.55, y + sin(a) * u * 0.55),
          twig,
        );
      }
    } else if (d.kind == 2) {
      // Sandstone rock
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: u * 0.85, height: u * 0.22),
        shadow,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y - u * 0.15), width: u * 0.75, height: u * 0.45),
        Paint()..color = const Color(0xFFBCAAA4),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x - u * 0.1, y - u * 0.22), width: u * 0.3, height: u * 0.16),
        Paint()..color = const Color(0xFFD7CCC8),
      );
    } else {
      // Sand dune
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: u * 1.6, height: u * 0.4),
        Paint()..color = const Color(0x22FFFFFF),
      );
    }
  }

  // True if a point is on (or too close to) the road
  bool isOnRoad(Vector2 p, {double margin = 25}) {
    final limit = pathWidth / 2 + margin;
    for (var i = 0; i < waypoints.length - 1; i++) {
      if (_distanceToSegment(p, waypoints[i], waypoints[i + 1]) < limit) {
        return true;
      }
    }
    return false;
  }

  // Shortest distance from a point to a line segment a-b
  double _distanceToSegment(Vector2 p, Vector2 a, Vector2 b) {
    final ab = b - a;
    final lengthSquared = ab.length2;
    if (lengthSquared == 0) return p.distanceTo(a);
    final t = ((p - a).dot(ab) / lengthSquared).clamp(0.0, 1.0).toDouble();
    final closest = a + ab * t;
    return p.distanceTo(closest);
  }
}