extends Resource
class_name Objective

# Base class for mission win conditions. Subclass and override is_satisfied().
# BattleMap polls the mission's objective at trigger points (unit death,
# turn start) and calls show_victory when satisfied.

func is_satisfied(_battle: BattleMap) -> bool:
	push_warning("Objective.is_satisfied not overridden by subclass")
	return false
