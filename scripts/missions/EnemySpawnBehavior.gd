extends MissionBehavior
class_name EnemySpawnBehavior

# Spawns one enemy at a random walkable cell at the end of each enemy turn,
# for the first `spawn_waves` enemy turns of the mission.

@export var spawn_stats: UnitStats
@export var spawn_waves: int = 0


func on_enemy_turn_end(battle: BattleMap, wave: int) -> void:
	if spawn_stats == null or wave > spawn_waves:
		return
	battle.spawn_enemy(spawn_stats)
