extends MissionBehavior
class_name EnemySpawnBehavior

# Spawns one enemy at a random walkable cell at the end of each round,
# for the first `spawn_rounds` rounds of the mission.

@export var spawn_stats: UnitStats
@export var spawn_rounds: int = 0


func on_round_end(battle: BattleMap, round_number: int) -> void:
	if spawn_stats == null or round_number > spawn_rounds:
		return
	battle.spawn_enemy(spawn_stats)
