import 'dart:ui';

class EnemyType {
  const EnemyType({
    required this.name,
    required this.speed,
    required this.health,
    required this.reward,
    required this.bodyColor,
    required this.outlineColor,
    required this.sizeFactor,
    this.lifeDamage = 1,
  });

  final String name;
  final double speed;
  final double health;
  final int reward;
  final Color bodyColor;
  final Color outlineColor;
  final double sizeFactor;
  final int lifeDamage;

  static const goblin = EnemyType(
    name: 'Goblin',
    speed: 90,
    health: 120,
    reward: 10,
    bodyColor: Color(0xFF7ED321),
    outlineColor: Color(0xFF2D5A0E),
    sizeFactor: 0.7,
    lifeDamage: 1,
  );

  static const wolf = EnemyType(
    name: 'Wolf',
    speed: 160,
    health: 70,
    reward: 8,
    bodyColor: Color(0xFFB0BEC5),
    outlineColor: Color(0xFF37474F),
    sizeFactor: 0.6,
    lifeDamage: 1,
  );

  static const orc = EnemyType(
    name: 'Orc',
    speed: 60,
    health: 400,
    reward: 25,
    bodyColor: Color(0xFF2E7D32),
    outlineColor: Color(0xFF1B3D1E),
    sizeFactor: 0.95,
    lifeDamage: 2,
  );

  static const dragon = EnemyType(
    name: 'Dragon',
    speed: 45,
    health: 2500,
    reward: 120,
    bodyColor: Color(0xFFE53935),
    outlineColor: Color(0xFF7F0000),
    sizeFactor: 1.4,
    lifeDamage: 5,
  );

  static const bear = EnemyType(
    name: 'Bear',
    speed: 50,
    health: 700,
    reward: 40,
    bodyColor: Color(0xFF8D5524),
    outlineColor: Color(0xFF3E2410),
    sizeFactor: 1.15,
    lifeDamage: 3,
  );

  static const spider = EnemyType(
    name: 'Spider',
    speed: 120,
    health: 100,
    reward: 12,
    bodyColor: Color(0xFF4A148C),
    outlineColor: Color(0xFF12005E),
    sizeFactor: 0.7,
    lifeDamage: 1,
  );

  static const snake = EnemyType(
    name: 'Snake',
    speed: 135,
    health: 90,
    reward: 11,
    bodyColor: Color(0xFF558B2F),
    outlineColor: Color(0xFF1B3D0E),
    sizeFactor: 0.65,
    lifeDamage: 1,
  );

  static const skull = EnemyType(
    name: 'Skull',
    speed: 75,
    health: 260,
    reward: 18,
    bodyColor: Color(0xFFECEFF1),
    outlineColor: Color(0xFF455A64),
    sizeFactor: 0.85,
    lifeDamage: 2,
  );

  static const minotaur = EnemyType(
    name: 'Minotaur',
    speed: 45,
    health: 1100,
    reward: 60,
    bodyColor: Color(0xFF6D4C41),
    outlineColor: Color(0xFF2E1B14),
    sizeFactor: 1.25,
    lifeDamage: 4,
  );
}