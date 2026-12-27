class TowerType {
  const TowerType({
    required this.name,
    required this.cost,
    required this.rangeFactor,
    required this.damage,
    required this.fireRate,
    this.splashFactor = 0,
    this.slowFactor = 0,
    this.slowSeconds = 0,
    this.burnDps = 0,
    this.burnSeconds = 0,
  });

  final String name;
  final int cost;
  final double rangeFactor;
  final double damage;
  final double fireRate;
  final double splashFactor;
  final double slowFactor;
  final double slowSeconds;
  final double burnDps;
  final double burnSeconds;

  static const archer = TowerType(
    name: 'Archer',
    cost: 50,
    rangeFactor: 0.28,
    damage: 25,
    fireRate: 0.8,
  );

  static const cannon = TowerType(
    name: 'Cannon',
    cost: 100,
    rangeFactor: 0.24,
    damage: 45,
    fireRate: 2.0,
    splashFactor: 1.3,
  );

  static const frost = TowerType(
    name: 'Frost',
    cost: 75,
    rangeFactor: 0.22,
    damage: 8,
    fireRate: 1.0,
    slowFactor: 0.5,
    slowSeconds: 2.0,
  );

  static const fire = TowerType(
    name: 'Fire',
    cost: 90,
    rangeFactor: 0.23,
    damage: 10,
    fireRate: 1.2,
    burnDps: 20,
    burnSeconds: 3,
  );

  static const gun = TowerType(
    name: 'Gun',
    cost: 120,
    rangeFactor: 0.3,
    damage: 12,
    fireRate: 0.2,
  );

  static const soldier = TowerType(
    name: 'Soldier',
    cost: 60,
    rangeFactor: 0,
    damage: 0,
    fireRate: 1,
  );
}