import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:flutter/material.dart' show TextStyle, FontWeight, Shadow;
import '../kingdom_game.dart';
import 'maps.dart';
import 'waves.dart';

class Hud extends Component with HasGameReference<KingdomGame> {
  Hud() : super(priority: 100); // drawn on top of everything

  static TextPaint _text(Color color, double size) => TextPaint(
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.bold,
          shadows: const [Shadow(color: Color(0xFF000000), blurRadius: 4)],
        ),
      );

  final TextPaint _small = _text(const Color(0xFFFFFFFF), 22);
  final TextPaint _name = _text(const Color(0xFFFFFFFF), 18);
  final TextPaint _cost = _text(const Color(0xFFFFE082), 16);
  final TextPaint _costBad = _text(const Color(0xFFFF8A80), 16);
  final TextPaint _banner = _text(const Color(0xFFFFD54F), 48);
  final TextPaint _lose = _text(const Color(0xFFFF5252), 56);
  final TextPaint _win = _text(const Color(0xFF69F0AE), 56);
  final TextPaint _title = _text(const Color(0xFFFFD54F), 64);
  final TextPaint _tagline = _text(const Color(0xFFFFFFFF), 22);
  final TextPaint _info = _text(const Color(0xFFFFFFFF), 18);

  // Draws a rounded button. With a subtitle, the text takes two lines.
  void _button(
    Canvas canvas,
    Rect rect,
    Color fill,
    String title, {
    String? subtitle,
    bool subtitleBad = false,
    bool highlight = false,
  }) {
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(12));
    canvas.drawRRect(rr, Paint()..color = fill);
    canvas.drawRRect(
      rr,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = highlight ? 4 : 2,
    );

    if (subtitle == null) {
      _name.render(canvas, title, Vector2(rect.center.dx, rect.center.dy),
          anchor: Anchor.center);
    } else {
      _name.render(canvas, title, Vector2(rect.center.dx, rect.top + 18),
          anchor: Anchor.center);
      (subtitleBad ? _costBad : _cost).render(
        canvas,
        subtitle,
        Vector2(rect.center.dx, rect.top + 40),
        anchor: Anchor.center,
      );
    }
  }

  @override
  void render(Canvas canvas) {
    final w = game.size.x;
    final h = game.size.y;

    // Start screen with map selection
    if (!game.started) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()..color = const Color(0xAA000000),
      );
      _title.render(canvas, 'KINGDOM DEFENSE', Vector2(w / 2, h * 0.25),
          anchor: Anchor.center);
      _tagline.render(
        canvas,
        'Stop the monsters before they reach your castle!',
        Vector2(w / 2, h * 0.40),
        anchor: Anchor.center,
      );
      _tagline.render(
        canvas,
        'Choose your battlefield',
        Vector2(w / 2, h * 0.52),
        anchor: Anchor.center,
      );
      for (var i = 0; i < allMaps.length; i++) {
        _button(
          canvas,
          game.mapButtonRect(i),
          const Color(0xFF43A047),
          allMaps[i].name,
          subtitle: 'Best: ${game.bestScores[allMaps[i].name] ?? 0}',
        );
      }
            _button(canvas, game.leaderboardButtonRect, const Color(0xFF1E88E5), 'Leaderboard');
      _button(canvas, game.logoutButtonRect, const Color(0xFF6D4C41), 'Log out');
      if (game.playerName.isNotEmpty) {
        _info.render(canvas, 'Player: ${game.playerName}', Vector2(16, 12));
      }
      return;
    }
        // Red flash when the castle is hit
    if (game.damageFlash > 0) {
      final a = (game.damageFlash.clamp(0.0, 0.4) / 0.4 * 90).round();
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()..color = Color.fromARGB(a, 255, 0, 0),
      );
    }

    // Top bar
    final lives = game.lives < 0 ? 0 : game.lives;
    _small.render(
      canvas,
      'Gold: ${game.gold}     Lives: $lives     Wave: ${game.waveNumber}/${waves.length}',
      Vector2(16, 12),
    );
    _button(
      canvas,
      game.pauseRect,
      const Color(0xCC3E2723),
      game.userPaused ? 'Resume' : 'Pause',
    );

    // Tower build bar
    for (var i = 0; i < game.towerTypes.length; i++) {
      final type = game.towerTypes[i];
      final selected = type == game.selectedTower;
      _button(
        canvas,
        game.buttonRect(i),
        selected ? const Color(0xFFFFB300) : const Color(0xCC3E2723),
        type.name,
        subtitle: '${type.cost} gold',
        subtitleBad: game.gold < type.cost,
        highlight: selected,
      );
    }

    // Upgrade and sell panel for the selected tower
    final t = game.selectedTowerObj;
    if (t != null) {
      _info.render(
        canvas,
        '${t.type.name} - Level ${t.level}',
        Vector2(game.upgradeRect.left, game.upgradeRect.top - 14),
      );

      if (t.canUpgrade) {
        final affordable = game.gold >= t.upgradeCost;
        _button(
          canvas,
          game.upgradeRect,
          affordable ? const Color(0xFF1E88E5) : const Color(0xCC37474F),
          'Upgrade',
          subtitle: '${t.upgradeCost} gold',
          subtitleBad: !affordable,
        );
      } else {
        _button(canvas, game.upgradeRect, const Color(0xCC37474F), 'MAX LEVEL');
      }

      _button(
        canvas,
        game.sellRect,
        const Color(0xFFC62828),
        'Sell',
        subtitle: '+${t.sellValue} gold',
      );
    }

    // Wave banner
    if (game.bannerTimer > 0) {
      _banner.render(canvas, game.bannerText, Vector2(w / 2, h * 0.3),
          anchor: Anchor.center);
    }

    if (game.userPaused) {
      _banner.render(canvas, 'PAUSED', Vector2(w / 2, h / 2),
          anchor: Anchor.center);
    }

    // End screens
    if (game.isGameOver || game.victory) {
            _tagline.render(
        canvas,
        'Score: ${game.score}',
        Vector2(w / 2, h / 2 - 76),
        anchor: Anchor.center,
      );
      if (game.saveStatus.isNotEmpty) {
        _info.render(
          canvas,
          game.saveStatus,
          Vector2(w / 2, h / 2 - 48),
          anchor: Anchor.center,
        );
      }
      if (game.isGameOver) {
        _lose.render(canvas, 'GAME OVER', Vector2(w / 2, h / 2),
            anchor: Anchor.center);
      } else {
        _win.render(canvas, 'VICTORY!', Vector2(w / 2, h / 2),
            anchor: Anchor.center);
      }
      _button(canvas, game.centerButtonRect, const Color(0xFF43A047), 'PLAY AGAIN');
      _button(canvas, game.menuButtonRect, const Color(0xFF6D4C41), 'MENU');
    }
  }
}