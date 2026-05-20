extends Resource
class_name MissionBehavior

# Base class for per-mission hooks into the battle loop.
# Subclass and override the methods you need; unused hooks are no-ops.

func on_round_end(_battle: BattleMap, _round_number: int) -> void:
	pass
