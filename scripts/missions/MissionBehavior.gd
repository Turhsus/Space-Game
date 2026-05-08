extends Resource
class_name MissionBehavior

# Base class for per-mission hooks into the battle loop.
# Subclass and override the methods you need; unused hooks are no-ops.

func on_enemy_turn_end(_battle: BattleMap, _wave: int) -> void:
	pass
