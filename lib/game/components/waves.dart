import 'enemy_type.dart';

class SpawnGroup {
  const SpawnGroup(this.type, this.count, this.interval);
  final EnemyType type;
  final int count;
  final double interval; // seconds between enemies of this group
}

class Wave {
  const Wave(this.groups);
  final List<SpawnGroup> groups;
}

const List<Wave> waves = [
  Wave([SpawnGroup(EnemyType.goblin, 8, 1.4)]),
  Wave([
    SpawnGroup(EnemyType.goblin, 8, 1.1),
    SpawnGroup(EnemyType.wolf, 6, 0.8),
  ]),
  Wave([
    SpawnGroup(EnemyType.orc, 3, 2.5),
    SpawnGroup(EnemyType.goblin, 10, 1.0),
  ]),
  Wave([
    SpawnGroup(EnemyType.wolf, 14, 0.6),
    SpawnGroup(EnemyType.orc, 5, 2.0),
  ]),
  Wave([
    SpawnGroup(EnemyType.goblin, 14, 0.7),
    SpawnGroup(EnemyType.wolf, 8, 0.6),
    SpawnGroup(EnemyType.orc, 4, 1.8),
  ]),
  Wave([
    SpawnGroup(EnemyType.orc, 8, 1.5),
    SpawnGroup(EnemyType.wolf, 12, 0.5),
  ]),
  Wave([
    SpawnGroup(EnemyType.goblin, 20, 0.5),
    SpawnGroup(EnemyType.orc, 8, 1.3),
    SpawnGroup(EnemyType.wolf, 10, 0.5),
  ]),
  Wave([
    SpawnGroup(EnemyType.goblin, 12, 0.6),
    SpawnGroup(EnemyType.orc, 8, 1.4),
    SpawnGroup(EnemyType.dragon, 1, 1.0),
  ]),
];