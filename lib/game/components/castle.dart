import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/sprite.dart';
import '../kingdom_game.dart';
import '../sprites.dart';
import 'game_map.dart';

class Castle extends Component with HasGameReference<KingdomGame> {
  Castle(this.gameMap) : super(priority: 5); // drawn above the enemies

  final GameMap gameMap;
  late final Sprite _sprite;

  @override
  Future<void> onLoad() async {
    _sprite = await game.loadSprite('buildings/castle.png');
  }

  @override
  void render(Canvas canvas) {
    if (gameMap.waypoints.isEmpty) return;

    final end = gameMap.waypoints.last;
    final height = gameMap.pathWidth * 3.2; // change this to resize the castle
    final width = height * _sprite.srcSize.x / _sprite.srcSize.y;

    // The castle stands at the end of the road, partly off the screen edge
    final center = Vector2(end.x - width * 0.15, end.y - height * 0.1);

    // Shadow on the ground
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.x, end.y + height * 0.2),
        width: width * 0.8,
        height: height * 0.12,
      ),
      Paint()..color = const Color(0x44000000),
    );

    drawSpriteCentered(canvas, _sprite, center, height);
  }
}