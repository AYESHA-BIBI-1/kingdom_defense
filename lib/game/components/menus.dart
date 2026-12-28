import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import '../kingdom_game.dart';

// Difficulty picker, pause menu and meteor button
class Menus extends Component with HasGameReference<KingdomGame> {
  Menus() : super(priority: 100);

  void _button(Canvas c, Rect r, String text, Color color) {
    final box = RRect.fromRectAndRadius(r, const Radius.circular(12));
    c.drawRRect(box, Paint()..color = color);
    c.drawRRect(
        box,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFFFFD54F));
    TextPaint(
      style: TextStyle(
          color: const Color(0xFFFFFFFF),
          fontSize: r.width < 110 ? 14 : 20,
          fontWeight: FontWeight.bold),
    ).render(c, text, Vector2(r.center.dx, r.center.dy), anchor: Anchor.center);
  }

  @override
  void render(Canvas canvas) {
    const dark = Color(0xEE263238);
    if (!game.started) {
      for (var i = 0; i < game.levels.length; i++) {
        _button(canvas, game.levelRect(i), game.levels[i].name,
            i == game.level ? const Color(0xFFB71C1C) : dark);
      }
    } else if (game.userPaused) {
      canvas.drawRect(Rect.fromLTWH(0, 0, game.size.x, game.size.y),
          Paint()..color = const Color(0xBB000000));
      const names = ['Resume', 'Play Again', 'Main Menu'];
      for (var i = 0; i < 3; i++) {
        _button(canvas, game.pauseMenuRect(i), names[i], dark);
      }
    } else if (!game.isGameOver && !game.victory) {
      final wait = game.meteorWait;
      _button(canvas, game.meteorRect, wait > 0 ? '${wait.ceil()}s' : 'METEOR',
          wait > 0 ? dark : const Color(0xFFD84315));
    }
  }
}